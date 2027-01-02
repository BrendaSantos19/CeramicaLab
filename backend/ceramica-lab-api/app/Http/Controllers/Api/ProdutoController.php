<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ComprarProdutoRequest;
use App\Http\Requests\CriarProdutoRequest;
use App\Models\Produto;
use App\Models\UtilizadorSubmissao;
use App\Services\LimiteDiarioIA;
use App\Services\SugestaoPrecoService;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

class ProdutoController extends Controller
{
    public function elegiveis()
    {
        $conta = request()->user();
        $pecas = UtilizadorSubmissao::paraVenda($conta)
            ->with('modelo:id,titulo')
            ->latest('id')->get(['id', 'modelo_id'])
            ->map(fn ($peca) => ['id' => (int) $peca->id, 'titulo' => $peca->modelo->titulo]);

        return response()->json($pecas);
    }

    public function sugerirPreco(
        Request $request,
        SugestaoPrecoService $precos
    ): JsonResponse {
        $dados = $request->validate([
            'submissao_id' => [
                'required',
                'integer',
                'min:1',
            ],

            'custo_materiais' => [
                'required',
                'numeric',
                'min:0',
                'max:9999999.99',
                'decimal:0,2',
            ],

            'custo_envio' => [
                'required',
                'numeric',
                'min:0',
                'max:9999999.99',
                'decimal:0,2',
            ],
        ]);

        if (! config('services.azure_openai.enabled')) {
            return response()->json([
                'message' => 'A sugestão de preço está indisponível.',
                'codigo' => 'ia_desativada',
            ], 503);
        }

        try {
            $resultado = $precos->sugerirParaPeca(
                $request->user(),
                (int) $dados['submissao_id'],
                (float) $dados['custo_materiais'],
                (float) $dados['custo_envio']
            );

            return response()->json([
                'data' => $resultado,
            ]);

        } catch (ModelNotFoundException $e) {

            return response()->json([
                'message' => 'Peça indisponível para venda.',
            ], 404);

        } catch (LimiteDiarioIA $e) {

            return response()->json([
                'message' => 'O limite diário de IA foi atingido.',
                'codigo' => 'limite_diario',
            ], 429);

        } catch (\InvalidArgumentException $e) {

            return response()->json([
                'message' => 'Verifica os dados introduzidos.',
            ], 422);

        } catch (RuntimeException $e) {

            $estado = match ($e->getCode()) {
                423 => 423,
                429 => 429,
                default => 503,
            };

            return response()->json([
                'message' => 'Não foi possível sugerir um preço.',
                'codigo' => 'sugestao_indisponivel',
            ], $estado);
        }
    }

    private function ficheiro(Produto $p): string
    {
        return "contactos/{$p->utilizador_id}/{$p->id}.enc";
    }

    private function ficha(Produto $p): array
    {
        $raw = Storage::disk('local')->get($this->ficheiro($p));
        $texto = $raw === null ? '' : Crypt::decryptString($raw);
        // Compatibilidade com o contacto único do K10.6.
        if (str_starts_with($texto, '{')) {
            return json_decode($texto, true, flags: JSON_THROW_ON_ERROR);
        }

        return ['whatsapp' => $texto ?: null, 'email_contacto' => null, 'quantidade' => 1, 'vendidas' => 0];
    }

    private function publicarDados(Produto $p): Produto
    {
        $f = $this->ficha($p);
        $p->quantidade = $f['quantidade'];
        $p->canal = $f['email_contacto'] ? 'email' : 'whatsapp';

        return $p->makeHidden(['custo_envio', 'custo_materiais']);
    }

    public function vender(Request $request, $id)
    {
        $dados = $request->validate(['quantidade' => 'required|integer|between:1,9999', 'anterior' => 'required|integer|min:1']);

        return DB::transaction(function () use ($request, $id, $dados) {
            $p = Produto::where('utilizador_id', $request->user()->id)->lockForUpdate()->findOrFail($id);
            abort_unless($p->estado_moderacao === 'ativo' && $this->editavel($p)->exists(), 409);
            $f = $this->ficha($p);
            abort_if((int) $dados['anterior'] !== $f['quantidade'], 409);
            $n = (int) $dados['quantidade'];
            abort_if($n > $f['quantidade'], 422);
            $f['quantidade'] -= $n;
            $f['vendidas'] += $n;
            if ($f['quantidade'] === 0) {
                $p->update(['estado' => 'Indisponivel']);
                $f['whatsapp'] = $f['email_contacto'] = null;
            }
            $this->guardarFicha($p, json_encode($f, JSON_THROW_ON_ERROR));

            return response()->json(['quantidade' => $f['quantidade'], 'vendidas' => $f['vendidas']]);
        });
    }

    private function guardarFicha(Produto $p, ?string $numero): void
    {
        $disco = Storage::disk('local');
        $path = $this->ficheiro($p);
        $ok = $numero ? $disco->put($path, Crypt::encryptString($numero)) : $disco->delete($path);
        abort_unless($ok, 503, 'Não foi possível guardar o contacto.');
    }

    public function contacto(Request $request, $id)
    {
        $p = Produto::where('estado', 'Disponivel')->where('estado_moderacao', 'ativo')
            ->whereHas('vendedor', fn ($q) => $q->where('estado_conta', 'ativo'))->findOrFail($id);
        abort_if($p->utilizador_id == $request->user()->id, 403);

        return response()->json(array_intersect_key($this->ficha($p), ['whatsapp' => true, 'email_contacto' => true]))->header('Cache-Control', 'private, no-store');
    }

    public function index()
    {
        return response()->json(
            Produto::with('vendedor:id,nome')->where('estado', 'Disponivel')
                ->where('estado_moderacao', 'ativo')->get()->map(fn ($p) => $this->publicarDados($p))
        );
    }

    public function store(
        CriarProdutoRequest $request
    ) {
        $produto = DB::transaction(function () use ($request) {
            $conta = $request->user();
            $id = $request->integer('submissao_id');
            UtilizadorSubmissao::where('utilizador_id', $conta->id)->lockForUpdate()->findOrFail($id);
            abort_unless(UtilizadorSubmissao::paraVenda($conta)->whereKey($id)->exists(),
                400, 'Esta peça já não está disponível para venda.');

            // A revisão administrativa usa o estado oculto já existente.
            $novo = Produto::create([
                'utilizador_id' => $conta->id,
                'submissao_id' => $id,
                'upload_id' => $request->integer('upload_id'),
                'titulo' => $request->titulo,
                'descricao' => $request->descricao ?? '',
                'preco_final' => $request->preco_final,
                'custo_envio' => $request->custo_envio,
                'custo_materiais' => $request->custo_materiais,
                'estado' => 'Disponivel',
                'estado_moderacao' => 'oculto',
                'data_criacao' => now(),
            ]);
            $this->guardarFicha($novo, json_encode(['whatsapp' => $request->validated('whatsapp'), 'email_contacto' => $request->validated('email_contacto'), 'quantidade' => $request->integer('quantidade'), 'vendidas' => 0], JSON_THROW_ON_ERROR));

            return $novo;
        });

        return response()->json([
            'message' => 'Anúncio enviado para avaliação.',
            'data' => $produto,
        ], 201);
    }

    public function show($id)
    {
        return response()->json(
            $this->publicarDados(Produto::with('vendedor:id,nome')->where('estado_moderacao', 'ativo')->findOrFail($id))
        );
    }

    public function meus(Request $request)
    {
        return response()->json(Produto::where('utilizador_id', $request->user()->id)
            ->latest('id')->get(['id', 'utilizador_id', 'titulo', 'descricao', 'preco_final', 'custo_envio', 'custo_materiais',
                'upload_id', 'submissao_id', 'estado', 'estado_moderacao'])
            ->each(fn ($p) => $p->forceFill($this->ficha($p))))->header('Cache-Control', 'private, no-store');
    }

    private function editavel(Produto $produto)
    {
        return Produto::whereKey($produto->id)->where('estado', 'Disponivel')
            ->whereIn('estado_moderacao', ['ativo', 'oculto'])
            ->whereNull('comprador_id')->whereNull('transacao_pagamento_id');
    }

    public function update(
        CriarProdutoRequest $request,
        $id
    ) {
        return DB::transaction(function () use ($request, $id) {
            $produto = Produto::where('utilizador_id', $request->user()->id)->lockForUpdate()->findOrFail($id);
            $f = $this->ficha($produto);
            abort_if($request->integer('anterior', 1) !== $f['quantidade'], 409);
            abort_if($produto->submissao_id !== (int) $request->submissao_id, 422);

            $alterados = $this->editavel($produto)->update([
                'estado_moderacao' => 'oculto',
                'titulo' => $request->titulo,
                'descricao' => $request->has('descricao') ? ($request->descricao ?? '') : $produto->descricao,
                'preco_final' => $request->preco_final,
                'custo_envio' => $request->custo_envio,
                'custo_materiais' => $request->custo_materiais,
                'upload_id' => $request->upload_id,
            ]);

            abort_unless($alterados, 409, 'Anúncio indisponível.');
            $f['whatsapp'] = $request->validated('whatsapp');
            $f['email_contacto'] = $request->validated('email_contacto');
            $f['quantidade'] = $request->integer('quantidade');
            $this->guardarFicha($produto, json_encode($f, JSON_THROW_ON_ERROR));
            $produto->refresh();

            return response()->json([
                'message' => 'Produto atualizado.',
                'data' => $produto,
            ]);
        });

    }

    public function destroy($id)
    {
        $produto = Produto::findOrFail($id);
        $conta = request()->user();
        abort_unless($produto->utilizador_id === $conta->id || $conta->perfil === 'administrador', 403);

        abort_unless($this->editavel($produto)->delete(), 409, 'Anúncio indisponível.');

        $this->guardarFicha($produto, null);

        return response()->json([
            'message' => 'Produto removido.',
        ]);
    }

    public function comprar(ComprarProdutoRequest $request, $id)
    {
        $produto = Produto::where('estado_moderacao', 'ativo')->findOrFail($id);

        abort_if($produto->utilizador_id === $request->user()->id, 400, 'Não pode comprar a própria peça.');

        // A condição na própria escrita impede que duas compras substituam o comprador.
        $alterados = Produto::whereKey($produto->id)
            ->where('estado_moderacao', 'ativo')
            ->where('estado', 'Disponivel')
            ->whereNull('comprador_id')
            ->whereNull('transacao_pagamento_id')
            ->update([
                'estado' => 'Indisponivel',
                'comprador_id' => $request->validated('comprador_id'),
                'transacao_pagamento_id' => 'MOCK-'.Str::uuid(),
            ]);

        if (! $alterados) {
            return response()->json(['message' => 'Produto indisponível.'], 400);
        }

        return response()->json(['message' => 'Compra simulada com sucesso.', 'simulada' => true]);
    }
}

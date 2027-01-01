<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarEtapaRequest;
use App\Models\Modelo;
use App\Models\Utilizador;
use App\Models\UtilizadorSubmissao;
use App\Services\AvaliacaoService;
use App\Services\AzureOpenAIService;
use App\Services\GamificacaoService;
use App\Services\ImagemIAService;
use App\Services\LimiteDiarioIA;
use Illuminate\Contracts\Cache\LockProvider;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class SubmissaoEtapaController extends Controller
{
    private function validarEtapa($autor, UtilizadorSubmissao $peca, array $dados)
    {
        Modelo::verificarAcesso($autor, $peca->modelo_id);
        abort_if($peca->estado_geral !== 'Em Progresso' || $peca->percentagem_conclusao >= 100,
            409, 'Submissão já concluída.');

        $anteriores = $peca->etapas()->orderBy('id')->get();
        $ordem = AvaliacaoService::ETAPAS;
        $indice = $anteriores->count();
        $tipo = $dados['tipo_etapa'];
        abort_if(($ordem[$indice] ?? null) !== $tipo ||
            $anteriores->pluck('tipo_etapa')->all() !== array_slice($ordem, 0, $indice),
            409, 'Etapa repetida ou fora de sequência.');

        return $anteriores;
    }

    private function chave($peca, array $dados): string
    {
        return "avaliacao:{$peca->utilizador_id}:{$peca->modelo_id}:{$peca->id}:{$dados['tipo_etapa']}";
    }

    private function cacheAvaliacoes()
    {
        return Cache::store(app()->runningUnitTests() ? 'array' : 'file');
    }

    private function fotografias(array $dados): array
    {
        return [(int) $dados['upload_id'], (int) ($dados['upload_adicional_id'] ?? 0), $dados['acabamento'] ?? null];
    }

    public function avaliar(CriarEtapaRequest $request, ImagemIAService $imagens, AzureOpenAIService $ia): JsonResponse
    {
        return $this->exclusivo($request, fn () => $this->analisar($request, $imagens, $ia));
    }

    private function exclusivo(CriarEtapaRequest $request, callable $acao): JsonResponse
    {
        $store = $this->cacheAvaliacoes()->getStore();
        abort_unless($store instanceof LockProvider, 503);
        $lock = $store->lock('etapa:conta:'.$request->user()->id, 120 + (int) config('services.azure_openai.timeout'));

        return $lock->get($acao) ?: response()->json(['codigo' => 'em_curso'], 423);
    }

    // Compara apenas ficheiros com o mesmo tamanho. Não guarda imagens na cache.
    private function usada(int $autor, array $fotos, ImagemIAService $imagens): bool
    {
        $ids = DB::table('submissao_etapa as e')
            ->join('utilizador_submissao as s', 's.id', '=', 'e.submissao_id')
            ->join('upload as u', 'u.id', '=', 'e.upload_id')
            ->where('s.utilizador_id', $autor)
            ->whereIn('u.tamanho_bytes', array_column($fotos, 'tamanho_bytes'))
            ->distinct()->pluck('e.upload_id');
        foreach ($ids as $id) {
            $anterior = $imagens->preparar($autor, $id);
            if (in_array($anterior['data_url'], array_column($fotos, 'data_url'), true)) {
                return true;
            }
        }

        return false;
    }

    private function analisar(CriarEtapaRequest $request, ImagemIAService $imagens, AzureOpenAIService $ia): JsonResponse
    {
        $dados = $request->validated();
        $autor = $request->user();
        $peca = UtilizadorSubmissao::where('utilizador_id', $autor->id)->findOrFail($dados['submissao_id']);
        $this->validarEtapa($autor, $peca, $dados);
        abort_unless(config('services.azure_openai.enabled'), 503, 'A avaliação está desativada.');
        $modelo = $peca->modelo;
        [$principal,$extra,$acabamento] = $this->fotografias($dados);
        $cache = $this->cacheAvaliacoes();
        $chave = $this->chave($peca, $dados);
        $anterior = $cache->get($chave);
        if ($anterior && $anterior['fotos'] === $this->fotografias($dados) && isset($anterior['resposta'])) {
            return response()->json($anterior['resposta']);
        }
        try {
            $a = $imagens->preparar($autor->id, $principal);
            $c = $extra ? $imagens->preparar($autor->id, $extra) : null;
            $fotos = array_filter([$a, $c]);
            if (($c && $a['data_url'] === $c['data_url']) || $this->usada($autor->id, $fotos, $imagens)) {
                return response()->json(['codigo' => 'foto_repetida'], 422);
            }
            $assinatura = hash('sha256', json_encode([array_column($fotos, 'data_url'), $acabamento], JSON_THROW_ON_ERROR));
            if (($anterior['assinatura'] ?? null) === $assinatura) {
                $res = ['percentagem' => $anterior['nota'], 'avaliacao' => $anterior['avaliacao']];
            } else {
                $res = $ia->avaliarFotografia($autor->id, $modelo->titulo, $modelo->nivel->nome, $dados['tipo_etapa'], $a, $acabamento, true, $c);
            }
        } catch (LimiteDiarioIA $e) {
            return response()->json(['codigo' => 'limite_diario'], 429);
        } catch (\InvalidArgumentException $e) {
            abort(422, 'Verifica as fotografias e o acabamento.');
        } catch (\RuntimeException|\JsonException $e) {
            abort($e->getCode() === 429 ? 429 : 503, 'Não foi possível avaliar a peça.');
        }
        $nota = $res['percentagem'];
        $avaliacao = $res['avaliacao'];
        $id = null;
        if ($avaliacao['estado'] === 'avaliada' && $nota >= 50 && $nota <= 100) {
            $id = bin2hex(random_bytes(32));
        }
        $resposta = ['avaliacao_id' => $id, 'percentagem' => $nota, ...$avaliacao];
        abort_unless($cache->put($chave, [
            'id' => $id, 'fotos' => $this->fotografias($dados), 'nota' => $nota, 'feedback' => $avaliacao['feedback'],
            'assinatura' => $assinatura, 'avaliacao' => $avaliacao, 'resposta' => $resposta,
        ], now()->addMinutes(15)), 503);

        return response()->json($resposta);
    }

    public function store(
        CriarEtapaRequest $request,
        AvaliacaoService $avaliacao,
        GamificacaoService $gamificacao
    ): JsonResponse {
        $dados = $request->validated();

        return $this->exclusivo($request, fn () => DB::transaction(function () use ($dados, $avaliacao, $gamificacao, $request) {
            $autor = Utilizador::lockForUpdate()->findOrFail($request->user()->getKey());
            $peca = UtilizadorSubmissao::where('utilizador_id', $autor->id)->lockForUpdate()->findOrFail($dados['submissao_id']);
            $anteriores = $this->validarEtapa($autor, $peca, $dados);
            $indice = $anteriores->count();
            $ordem = AvaliacaoService::ETAPAS;
            $tipo = $dados['tipo_etapa'];
            $maximo = $peca->modelo->pontuacao_maxima;
            $resultado = $avaliacao->confirmar($tipo, $maximo, $dados['avaliacao_id'] ?? '', $this->fotografias($dados),
                $this->cacheAvaliacoes()->get($this->chave($peca, $dados)));
            $repeticao = UtilizadorSubmissao::where('utilizador_id', $autor->id)
                ->where('modelo_id', $peca->modelo_id)->where('estado_geral', 'Concluido')->exists();
            if ($repeticao) {
                $resultado['pontos'] = 0;
            }
            $etapa = $peca->etapas()->create([
                'upload_id' => $dados['upload_id'],
                'tipo_etapa' => $tipo,
                'data_avaliacao' => now(),
                ...$resultado,
            ]);

            $concluida = $indice + 1 === count($ordem);
            $peca->percentagem_conclusao = round(100 * ($indice + 1) / count($ordem), 2);
            if ($concluida) {
                $peca->estado_geral = 'Concluido';
                // Etapas anteriores à nova distribuição podem ter valores superiores.
                $peca->pontuacao_final = $repeticao ? 0 : min($maximo, $anteriores->sum('pontos') + $etapa->pontos);
            }
            $peca->save();

            return response()->json([
                'message' => $concluida ? 'Peça concluída com sucesso.' : 'Etapa criada.',
                'data' => $etapa,
                'avaliacao_simulada' => false,
                'percentagem_conclusao' => $peca->percentagem_conclusao,
                'pontuacao_final' => $peca->pontuacao_final,
                'repeticao' => $repeticao,
                ...($concluida && ! $repeticao ? $gamificacao->atualizarUtilizador($peca) : []),
            ], 201);
        }, 3));
    }
}

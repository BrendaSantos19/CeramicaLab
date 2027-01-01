<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarPostRequest;
use App\Models\Post;
use App\Models\Notificacao;
use App\Models\Utilizador;
use App\Models\Upload;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class PostController extends Controller
{
    public function editar(Request $request, int $id): JsonResponse
    {
        $autor = $request->user()->getKey();
        $post = Post::where('utilizador_id', $autor)->where('estado_moderacao', 'ativo')->findOrFail($id);
        $dados = $request->validate([
            'legenda' => ['required', 'string', 'max:1000'],
            'upload_id' => ['sometimes', 'bail', 'required', 'integer', 'between:1,2147483647', Upload::validarImagem('publicacao', $autor)],
        ]);
        $post->update($dados);

        return response()->json(['data' => $post]);
    }

    public function reportar(Request $request, int $id): JsonResponse
    {
        $remetente = (int) $request->user()->getKey();
        $dados = $request->validate(['motivo' => ['required', 'string', 'max:140']]);
        DB::transaction(function () use ($id, $remetente, $dados) {
            $post = Post::where('estado_moderacao', 'ativo')->lockForUpdate()->findOrFail($id);
            abort_if((int) $post->utilizador_id === $remetente, 403);
            $admins = Utilizador::where('perfil', 'administrador')->where('estado_conta', 'ativo')->pluck('id');
            abort_if($admins->isEmpty(), 503, 'Não há administradores ativos.');
            $prefixo = "Publicação #{$id} · ";
            foreach ($admins as $admin) {
                $chaves = ['utilizador_id' => $admin, 'remetente_id' => $remetente, 'tipo' => 'denuncia'];
                if (Notificacao::where($chaves)->where('lida', false)->where('mensagem', 'like', $prefixo.'%')->exists()) {
                    continue;
                }
                Notificacao::create([...$chaves, 'mensagem' => $prefixo.$dados['motivo'], 'lida' => false, 'data_criacao' => now()]);
            }
        });

        return response()->json(['message' => 'Denúncia registada.']);
    }

    public function comunidade(Request $request): JsonResponse
    {
        $autor = $request->user()->getKey();
        $lista = Post::where('estado_moderacao', 'ativo')
            ->with('upload:id,tipo_upload,caminho,mime_type')
            ->addSelect(['nome_autor' => Utilizador::select('nome')->whereColumn('utilizador.id', 'post.utilizador_id')])
            ->withCount(['gostos as total', 'gostos as gostei' => fn ($q) => $q->where('utilizador_id', $autor)])
            ->withCasts(['gostei' => 'boolean', 'total' => 'integer'])
            ->orderByDesc('data_criacao')->orderByDesc('id')->get();

        // Registos antigos podem apontar para etapas privadas. Filtrar só na resposta.
        $lista = $lista->map(function (Post $post) {
            $foto = $post->upload;
            $dados = $post->unsetRelation('upload')->toArray();
            if ($foto?->tipo_upload !== 'publicacao' || ! $foto->formatoSuportado()) {
                $dados['upload_id'] = null;
            }

            return $dados;
        });

        return response()->json($lista)->header('Cache-Control', 'private, no-store');
    }

    public function index()
    {
        return response()->json(
            Post::where('estado_moderacao', 'ativo')->orderByDesc('data_criacao')
                ->get()
        );
    }

    public function store(
        CriarPostRequest $request
    )
    {
        $post = Post::create([
            'utilizador_id' => $request->utilizador_id,
            'submissao_id' => $request->submissao_id,
            'legenda' => $request->legenda,
            'upload_id' => $request->upload_id,
            'estado_moderacao' => 'ativo',
            'data_criacao' => now()
        ]);

        return response()->json([
            'message' => 'Publicação criada.',
            'data' => $post
        ], 201);
    }
}

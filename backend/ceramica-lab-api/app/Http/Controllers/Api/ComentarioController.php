<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Http\Requests\CriarComentarioRequest;
use App\Models\Comentario;

class ComentarioController extends Controller
{
    public function comunidade(int $id)
    {
        Post::where('estado_moderacao', 'ativo')->findOrFail($id);

        return response()->json(Comentario::where('post_id', $id)
            ->where('estado_moderacao', 'ativo')
            ->addSelect(['nome_autor' => \App\Models\Utilizador::select('nome')->whereColumn('utilizador.id', 'comentario.utilizador_id')])
            ->orderBy('data_criacao')->orderBy('id')->get());
    }

    public function index($postId)
    {
        Post::where('estado_moderacao', 'ativo')->findOrFail($postId);

        return response()->json(
            Comentario::where(
                'post_id',
                $postId
            )
            ->where('estado_moderacao', 'ativo')
            ->orderBy('data_criacao')
            ->get()
        );
    }

    public function store(
        CriarComentarioRequest $request
    )
    {
        $comentario = Comentario::create([
            'post_id' => $request->post_id,
            'utilizador_id' => $request->utilizador_id,
            'texto' => $request->texto,
            'estado_moderacao' => 'ativo',
            'data_criacao' => now()
        ]);

        return response()->json([
            'message' => 'Comentário criado.',
            'data' => [...$comentario->toArray(), 'nome_autor' => $request->user()->nome]
        ], 201);
    }
}

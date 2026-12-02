<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarComentarioRequest;
use App\Models\Comentario;

class ComentarioController extends Controller
{
    public function index($postId)
    {
        return response()->json(
            Comentario::where(
                'post_id',
                $postId
            )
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
            'data' => $comentario
        ], 201);
    }
}
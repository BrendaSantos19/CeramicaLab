<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarPostRequest;
use App\Models\Post;

class PostController extends Controller
{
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
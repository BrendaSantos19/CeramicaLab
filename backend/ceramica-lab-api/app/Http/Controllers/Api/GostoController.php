<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Http\Requests\CriarGostoRequest;
use App\Models\Gosto;

class GostoController extends Controller
{
    public function store(
        CriarGostoRequest $request
    )
    {
        $gostoExistente = Gosto::where(
            'post_id',
            $request->post_id
        )
        ->where(
            'utilizador_id',
            $request->utilizador_id
        )
        ->exists();

        if ($gostoExistente) {
            return response()->json([
                'message' => 'Já colocou gosto nesta publicação.'
            ], 400);
        }

        $gosto = Gosto::create([
            'post_id' => $request->post_id,
            'utilizador_id' => $request->utilizador_id,
            'data_criacao' => now()
        ]);

        return response()->json([
            'message' => 'Gosto registado.',
            'data' => $gosto
        ], 201);
    }

    public function count($postId)
    {
        Post::where('estado_moderacao', 'ativo')->findOrFail($postId);

        return response()->json([
            'total' => Gosto::where(
                'post_id',
                $postId
            )->count()
        ]);
    }
}
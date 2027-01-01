<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Post;
use App\Http\Requests\CriarGostoRequest;
use App\Models\Gosto;

class GostoController extends Controller
{
    public function store(CriarGostoRequest $request)
    {
        return $this->alterar((int) $request->post_id, (int) $request->user()->getKey(), true);
    }

    public function remover(\Illuminate\Http\Request $request, int $id)
    {
        return $this->alterar($id, (int) $request->user()->getKey(), false);
    }

    private function alterar(int $postId, int $autor, bool $adicionar)
    {
        return \Illuminate\Support\Facades\DB::transaction(function () use ($postId, $autor, $adicionar) {
            Post::where('estado_moderacao', 'ativo')->lockForUpdate()->findOrFail($postId);
            $chaves = ['post_id' => $postId, 'utilizador_id' => $autor];
            $gosto = null;
            if ($adicionar) {
                $gosto = Gosto::firstOrCreate($chaves, ['data_criacao' => now()]);
            } else {
                Gosto::where($chaves)->delete();
            }

            return response()->json([
                'data' => $gosto,
                'gostei' => $adicionar,
                'total' => Gosto::where('post_id', $postId)->count(),
            ], $gosto?->wasRecentlyCreated ? 201 : 200);
        }, 3);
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

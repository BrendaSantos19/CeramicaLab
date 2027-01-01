<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\SeguirUtilizadorRequest;
use App\Models\Seguir;

class SeguirController extends Controller
{
    public function index(\Illuminate\Http\Request $request): \Illuminate\Http\JsonResponse
    {
        $ids = Seguir::where('seguidor_id', $request->user()->getKey())
            ->distinct()->pluck('seguido_id')->map(fn ($id) => (int) $id);

        return response()->json(['seguidos' => $ids->values()]);
    }

    public function seguir(
        SeguirUtilizadorRequest $request
    )
    {
        if (
            $request->seguidor_id ==
            $request->seguido_id
        ) {
            return response()->json([
                'message' => 'Não pode seguir a própria conta.'
            ], 400);
        }

        $existe = Seguir::where(
            'seguidor_id',
            $request->seguidor_id
        )
        ->where(
            'seguido_id',
            $request->seguido_id
        )
        ->exists();

        if ($existe) {
            return response()->json([
                'message' => 'Já segue este utilizador.'
            ], 400);
        }

        $seguir = Seguir::create([
            'seguidor_id' => $request->seguidor_id,
            'seguido_id' => $request->seguido_id,
            'data_criacao' => now()
        ]);

        return response()->json([
            'message' => 'Utilizador seguido.',
            'data' => $seguir
        ], 201);
    }

    public function deixarSeguir(
        SeguirUtilizadorRequest $request
    )
    {
        Seguir::where(
            'seguidor_id',
            $request->seguidor_id
        )
        ->where(
            'seguido_id',
            $request->seguido_id
        )
        ->delete();

        return response()->json([
            'message' => 'Seguimento removido.'
        ]);
    }
}
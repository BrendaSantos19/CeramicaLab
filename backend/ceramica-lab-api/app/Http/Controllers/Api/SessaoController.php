<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use App\Services\Identidade;

class SessaoController extends Controller
{
    // Disponibilizar um Nonce para autenticação Google
    public function nonce(Identidade $identidade): JsonResponse
    {
        return response()->json([
            'nonce' => $identidade->gerarNonce(),
            'expires_in' => 300,
        ])->header('Cache-Control', 'no-store');
    }

    public function store(Request $request,Identidade $identidade): JsonResponse    {
        $data = $request->validate([
            'provedor' => 'required|in:google,microsoft',
            'id_token' => 'required|string|max:16384',
        ]);

        return response()->json($identidade->entrar($data['provedor'], $data['id_token']))
            ->header('Cache-Control', 'no-store');
    }

    public function show(Request $request): JsonResponse
    {
        return response()->json($request->user()->only(['id', 'nome', 'perfil', 'nivel_id']));
    }

    public function destroy(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }
}


<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Utilizador;
use App\Http\Requests\AtualizarPerfilRequest;

class PerfilController extends Controller
{
    public function show($id)
    {
        return response()->json(
            Utilizador::with('nivel')
                ->findOrFail($id)
        );
    }

    public function update(
        AtualizarPerfilRequest $request,
        $id
    )
    {
        $utilizador = Utilizador::findOrFail($id);

        $utilizador->update(
            $request->validated()
        );

        return response()->json([
            'message' => 'Perfil atualizado com sucesso.',
            'data' => $utilizador
        ]);
    }
}
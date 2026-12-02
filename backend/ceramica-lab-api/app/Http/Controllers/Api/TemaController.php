<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Tema;
use App\Models\UtilizadorTema;
use App\Http\Requests\TemaRequest;

class TemaController extends Controller
{
    public function index()
    {
        return response()->json(
            Tema::orderBy('nome')->get()
        );
    }

    public function associar(
        TemaRequest $request,
        $utilizadorId
    )
    {
        UtilizadorTema::firstOrCreate([
            'utilizador_id' => $utilizadorId,
            'tema_id' => $request->tema_id
        ]);

        return response()->json([
            'message' => 'Tema associado.'
        ]);
    }

    public function remover(
        TemaRequest $request,
        $utilizadorId
    )
    {
        UtilizadorTema::where(
            'utilizador_id',
            $utilizadorId
        )
        ->where(
            'tema_id',
            $request->tema_id
        )
        ->delete();

        return response()->json([
            'message' => 'Tema removido.'
        ]);
    }    
}

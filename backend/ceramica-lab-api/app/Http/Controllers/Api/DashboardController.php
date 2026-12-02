<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Utilizador;
use App\Models\UtilizadorMedalha;
use App\Models\UtilizadorSubmissao;

class DashboardController extends Controller
{
    public function show($id)
    {
        $utilizador = Utilizador::with('nivel')
            ->findOrFail($id);

        return response()->json([
            'utilizador' => $utilizador->nome,
            'nivel' => $utilizador->nivel->nome,
            'pontuacao_total' => $utilizador->pontuacao_total,

            'medalhas' => UtilizadorMedalha::where(
                'utilizador_id',
                $id
            )->count(),

            'submissoes_concluidas' =>
                UtilizadorSubmissao::where(
                    'utilizador_id',
                    $id
                )
                ->where(
                    'estado_geral',
                    'Concluido'
                )
                ->count(),

            'submissoes_em_progresso' =>
                UtilizadorSubmissao::where(
                    'utilizador_id',
                    $id
                )
                ->where(
                    'estado_geral',
                    'Em Progresso'
                )
                ->count(),
        ]);
    }
}
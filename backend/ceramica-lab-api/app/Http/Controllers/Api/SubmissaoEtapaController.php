<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarEtapaRequest;
use App\Models\SubmissaoEtapa;
use App\Models\UtilizadorSubmissao;

class SubmissaoEtapaController extends Controller
{
    public function store(
        CriarEtapaRequest $request
    )
    {
        $etapaExistente = SubmissaoEtapa::where(
            'submissao_id',
            $request->submissao_id
        )
        ->where(
            'tipo_etapa',
            $request->tipo_etapa
        )
        ->exists();

        if ($etapaExistente) {
            return response()->json([
                'message' => 'Esta etapa já foi submetida.'
            ], 400);
        }

        $etapa = SubmissaoEtapa::create([
            'submissao_id' => $request->submissao_id,
            'upload_id' => $request->upload_id,
            'tipo_etapa' => $request->tipo_etapa,
            'feedback' => 'Feedback de teste',
            'pontos' => rand(20, 30),
            'data_avaliacao' => now()
        ]);

        $submissao = UtilizadorSubmissao::findOrFail(
            $request->submissao_id
        );

        if ($submissao->percentagem_conclusao == 100) {
                return response()->json([
                    'message' => 'Submissão já concluída.'
                ], 400);
            }

        $quantidadeEtapas = SubmissaoEtapa::where(
            'submissao_id',
            $request->submissao_id
        )->count();

        if ($quantidadeEtapas == 1) {
            $submissao->percentagem_conclusao = 33.33;
        }

        if ($quantidadeEtapas == 2) {
            $submissao->percentagem_conclusao = 66.67;
        }

        if ($quantidadeEtapas == 3) {
            $submissao->percentagem_conclusao = 100;
            $submissao->estado_geral = 'Concluido';

            $submissao->pontuacao_final =
                SubmissaoEtapa::where(
                    'submissao_id',
                    $request->submissao_id
                )->sum('pontos');

            $utilizador = $submissao->utilizador;

            app(\App\Services\GamificacaoService::class)
                ->atualizarUtilizador(
                    $utilizador,
                    $submissao->pontuacao_final
                );    
        }

        $submissao->save();

        return response()->json([
            'message' => 'Etapa criada.',
            'data' => $etapa
        ], 201);
    }
}
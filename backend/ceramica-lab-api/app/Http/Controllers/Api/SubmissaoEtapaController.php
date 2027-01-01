<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\CriarEtapaRequest;
use App\Models\UtilizadorSubmissao;
use App\Services\AvaliacaoService;
use App\Services\GamificacaoService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class SubmissaoEtapaController extends Controller
{
    public function store(
        CriarEtapaRequest $request,
        AvaliacaoService $avaliacao,
        GamificacaoService $gamificacao
    ): JsonResponse {
        $dados = $request->validated();

        return DB::transaction(function () use ($dados, $avaliacao, $gamificacao, $request) {
            $autor = \App\Models\Utilizador::lockForUpdate()->findOrFail($request->user()->getKey());
            $peca = UtilizadorSubmissao::where('utilizador_id', $autor->id)->lockForUpdate()->findOrFail($dados['submissao_id']);
            \App\Models\Modelo::verificarAcesso($autor, $peca->modelo_id);
            abort_if($peca->estado_geral !== 'Em Progresso' || $peca->percentagem_conclusao >= 100,
                409, 'Submissão já concluída.');

            $anteriores = $peca->etapas()->orderBy('id')->get();
            $ordem = AvaliacaoService::ETAPAS;
            $indice = $anteriores->count();
            $tipo = $dados['tipo_etapa'];
            abort_if(($ordem[$indice] ?? null) !== $tipo ||
                $anteriores->pluck('tipo_etapa')->all() !== array_slice($ordem, 0, $indice),
                409, 'Etapa repetida ou fora de sequência.');

            $maximo = $peca->modelo->pontuacao_maxima;
            $resultado = $avaliacao->avaliar($tipo, $maximo);
            $repeticao = UtilizadorSubmissao::where('utilizador_id', $autor->id)
                ->where('modelo_id', $peca->modelo_id)->where('estado_geral', 'Concluido')->exists();
            if ($repeticao) {
                $resultado['pontos'] = 0;
            }
            $etapa = $peca->etapas()->create([
                'upload_id' => $dados['upload_id'],
                'tipo_etapa' => $tipo,
                'data_avaliacao' => now(),
                ...$resultado,
            ]);

            $concluida = $indice + 1 === count($ordem);
            $peca->percentagem_conclusao = round(100 * ($indice + 1) / count($ordem), 2);
            if ($concluida) {
                $peca->estado_geral = 'Concluido';
                // Etapas anteriores à nova distribuição podem ter valores superiores.
                $peca->pontuacao_final = $repeticao ? 0 : min($maximo, $anteriores->sum('pontos') + $etapa->pontos);
            }
            $peca->save();

            return response()->json([
                'message' => $concluida ? 'Peça concluída com sucesso.' : 'Etapa criada.',
                'data' => $etapa,
                'avaliacao_simulada' => true,
                'percentagem_conclusao' => $peca->percentagem_conclusao,
                'pontuacao_final' => $peca->pontuacao_final,
                'repeticao' => $repeticao,
                ...($concluida && ! $repeticao ? $gamificacao->atualizarUtilizador($peca) : []),
            ], 201);
        }, 3);
    }
}

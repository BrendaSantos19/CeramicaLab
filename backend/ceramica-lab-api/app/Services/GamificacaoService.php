<?php

namespace App\Services;

use App\Models\Medalha;
use App\Models\Nivel;
use App\Models\Utilizador;
use App\Models\UtilizadorMedalha;
use App\Models\UtilizadorSubmissao;

class GamificacaoService
{
    // Executar dentro da transação que conclui a peça.
    public function atualizarUtilizador(UtilizadorSubmissao $peca): array
    {
        $artista = Utilizador::lockForUpdate()->findOrFail($peca->utilizador_id);
        $anterior = $artista->nivel->ordem;
        $total = $artista->pontuacao_total + $peca->pontuacao_final;
        $nivel = Nivel::where('pontuacao_minima', '<=', $total)
            ->where(fn ($q) => $q->whereNull('pontuacao_maxima')
                ->orWhere('pontuacao_maxima', '>=', $total))
            ->sole();

        $artista->update(['pontuacao_total' => $total, 'nivel_id' => $nivel->id]);

        $novas = [];
        foreach (Medalha::all() as $medalha) {
            $primeira = in_array($medalha->nome, ['Primeira Peca', 'Primeira Peça'], true);
            $elegivel = $primeira
                ? $peca->estado_geral === 'Concluido'
                : $medalha->score_necessario !== null && $total >= $medalha->score_necessario;

            if ($elegivel) {
                $atribuicao = UtilizadorMedalha::firstOrCreate([
                    'utilizador_id' => $artista->id,
                    'medalha_id' => $medalha->id,
                ], ['data_atribuicao' => now()]);

                if ($atribuicao->wasRecentlyCreated) {
                    $novas[] = $medalha->nome;
                }
            }
        }

        return [
            'pontuacao_total' => $total,
            'nivel' => $nivel->nome,
            'subiu_nivel' => $nivel->ordem > $anterior,
            'novas_medalhas' => $novas,
        ];
    }
}

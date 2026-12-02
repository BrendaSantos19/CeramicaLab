<?php

namespace App\Services;

use App\Models\Nivel;
use App\Models\Utilizador;
use App\Models\UtilizadorMedalha;
use App\Models\Medalha;

class GamificacaoService
{
    public function atualizarUtilizador(
        Utilizador $utilizador,
        int $pontos
    )
    {
        $utilizador->pontuacao_total += $pontos;

        $nivel = Nivel::where(
            'pontuacao_minima',
            '<=',
            $utilizador->pontuacao_total
        )
        ->where(function ($query) use ($utilizador) {
            $query->whereNull('pontuacao_maxima')
                  ->orWhere(
                      'pontuacao_maxima',
                      '>=',
                      $utilizador->pontuacao_total
                  );
        })
        ->first();

        if ($nivel) {
            $utilizador->nivel_id = $nivel->id;
        }

        $utilizador->save();

        $this->atribuirMedalhas($utilizador);
    }

    private function atribuirMedalhas(
        Utilizador $utilizador
    )
    {
        $medalhas = Medalha::all();

        foreach ($medalhas as $medalha) {

            if (
                $medalha->score_necessario &&
                $utilizador->pontuacao_total >=
                $medalha->score_necessario
            ) {

                UtilizadorMedalha::firstOrCreate([
                    'utilizador_id' => $utilizador->id,
                    'medalha_id' => $medalha->id
                ], [
                    'data_atribuicao' => now()
                ]);
            }
        }
    }
}
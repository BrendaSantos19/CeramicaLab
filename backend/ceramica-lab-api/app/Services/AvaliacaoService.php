<?php

namespace App\Services;

class AvaliacaoService
{
    public const ETAPAS = ['Moldada', 'Seca_Lixada', 'Finalizada'];

    public function limite(string $tipo, int $maximo): int
    {
        $parcial = (int) round($maximo * 0.30);

        return match ($tipo) {
            'Moldada', 'Seca_Lixada' => $parcial,
            'Finalizada' => $maximo - 2 * $parcial,
        };
    }

    public function avaliar(string $tipo, int $maximo): array
    {
        // Resultado fixo para demonstrar o percurso sem analisar a fotografia.
        return [
            'pontos' => (int) round($this->limite($tipo, $maximo) * 0.80),
            'feedback' => 'Avaliação simulada (80%). A fotografia não foi analisada.',
        ];
    }
}

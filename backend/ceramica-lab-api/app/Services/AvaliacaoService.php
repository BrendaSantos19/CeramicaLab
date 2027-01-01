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

    public function confirmar(string $tipo, int $maximo, string $id, array $fotos, ?array $recibo): array
    {
        abort_unless(isset($recibo['id']) && hash_equals($recibo['id'], $id) && $recibo['fotos'] === $fotos,
            410, 'Avaliação inexistente ou expirada.');

        return [
            'pontos' => (int) round($this->limite($tipo, $maximo) * $recibo['nota'] / 100),
            'feedback' => $recibo['feedback'],
        ];
    }
}

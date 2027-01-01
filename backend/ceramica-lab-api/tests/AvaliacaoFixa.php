<?php

namespace Tests;

class AvaliacaoFixa extends \App\Services\AvaliacaoService
{
    public function confirmar(string $tipo, int $maximo, string $id, array $fotos, ?array $recibo): array
    {
        return parent::confirmar($tipo, $maximo, 'teste', $fotos, [
            'id' => 'teste', 'fotos' => $fotos, 'nota' => 80, 'feedback' => 'Teste local',
        ]);
    }
}
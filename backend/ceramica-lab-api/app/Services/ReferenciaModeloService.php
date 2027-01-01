<?php

namespace App\Services;

use Illuminate\Support\Str;
use RuntimeException;

class ReferenciaModeloService
{
    public function __construct(private readonly ImagemIAService $imagens) {}

    public function obter(string $titulo): array
    {
        $id = match (Str::slug($titulo)) {
            'gatinho-sentado' => 'missao_gato',
            'rosa-decorativa' => 'missao_rosa',
            'raposa-anime' => 'missao_raposa',
            'mini-dragao' => 'missao_dragao',
            'coruja-realista' => 'missao_coruja',
            default => throw new RuntimeException('Modelo sem referência.'),
        };
        $path = resource_path("dados/referencias/{$id}.png");
        if (!is_file($path) || !is_readable($path)) {
            throw new RuntimeException('Referência indisponível.');
        }
        $bytes = file_get_contents($path, false, null, 0, 2097153);
        if ($bytes === false) {
            throw new RuntimeException('Falha ao ler a referência.');
        }
        return $this->imagens->prepararConteudo($bytes, 'image/png');
    }
}

<?php

namespace App\Services;

use Illuminate\Support\Str;

class GuiaModeloService
{
    public function procurar(string $titulo): ?array
    {
        $caminho = resource_path('dados/guias.json');

        if (!is_file($caminho) || !is_readable($caminho)) {
            return null;
        }

        $conteudo = file_get_contents($caminho);

        if ($conteudo === false) {
            return null;
        }

        $guias = json_decode($conteudo, true);

        if (!is_array($guias)) {
            return null;
        }

        $tituloNormalizado = Str::slug($titulo);

        foreach ($guias as $guia) {
            if (!is_array($guia) || !is_string($guia['titulo'] ?? null)) {
                continue;
            }

            $nome = Str::slug($guia['titulo'] ?? '');

            if (
                $nome === $tituloNormalizado &&
                is_string($guia['materiais'] ?? null) &&
                filled($guia['materiais']) &&
                is_array($guia['passos'] ?? null) &&
                array_is_list($guia['passos']) &&
                $guia['passos'] !== [] &&
                array_filter($guia['passos'], fn ($passo) => !is_string($passo) || blank($passo)) === []
            ) {
                return $guia;
            }
        }

        return null;
    }

    public function instrucoes(string $titulo): string
    {
        $guia = $this->procurar($titulo);

        if ($guia === null) {
            return 'Ficha oficial indisponível. '
                . 'Não inventes instruções oficiais.';
        }

        $linhas = [
            'Materiais necessários:',
            $guia['materiais'],
            '',
            'Passo a passo oficial:'
        ];

        foreach ($guia['passos'] as $indice => $passo) {
            if (!is_string($passo)) {
                continue;
            }

            $numero = $indice + 1;

            $linhas[] = "{$numero}. {$passo}";
        }

        return implode("\n", $linhas);
    }
}
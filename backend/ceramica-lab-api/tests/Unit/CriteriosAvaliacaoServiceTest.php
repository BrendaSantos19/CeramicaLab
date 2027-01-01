<?php

use App\Services\AvaliacaoService;
use App\Services\CriteriosAvaliacaoService;

$pesos = [
    'Moldada' => ['semelhanca' => 35, 'proporcoes' => 25, 'elementos' => 25, 'unioes' => 15],
    'Seca_Lixada' => ['superficie' => 35, 'fissuras' => 25, 'unioes' => 20, 'preservacao' => 20],
    'Finalizada' => ['semelhanca' => 30, 'superficie' => 25, 'acabamento' => 25, 'criatividade' => 20],
];

it('prepara critérios e elementos próprios de cada missão', function ($titulo, $nivel, $elemento, $etapa) use ($pesos) {
    $servico = new CriteriosAvaliacaoService;
    $lista = $servico->criterios($etapa);
    $texto = $servico->prepararContexto($titulo, $nivel, $etapa);
    expect(array_keys($pesos))->toBe(AvaliacaoService::ETAPAS)
        ->and(array_map(fn ($item) => $item['peso'], $lista))->toBe($pesos[$etapa])
        ->and(array_sum(array_column($lista, 'peso')))->toBe(100)
        ->and($texto)->toContain("Modelo: $titulo", "Dificuldade: $nivel", "Etapa: $etapa", $elemento, $servico->orientacao($etapa));
    foreach ($lista as $id => $item) {
        expect($texto)->toContain("- $id: {$item['nome']} ({$item['peso']}%)");
    }
    foreach ($servico->elementos($titulo) as $parte) {
        expect($texto)->toContain("- $parte");
    }
    if ($etapa === 'Finalizada') {
        expect($texto)->toContain('Pintura e verniz são opcionais', 'ao natural', 'pontuação máxima')
            ->not->toContain('Qualidade da pintura');
    } else {
        expect($texto)->toContain('Não penalizes a ausência de pintura');
    }
})->with([
    ['Gatinho Sentado', 'Iniciante', 'Cauda curva'],
    ['Rosa Decorativa', 'Iniciante', 'Centro da flor'],
    ['Raposa Anime', 'Intermédio', 'Focinho pequeno'],
    ['Mini Dragão', 'Avançado', 'Cabeça com chifres'],
    ['Coruja Realista', 'Especialista', 'Textura das penas'],
])->with(['Moldada', 'Seca_Lixada', 'Finalizada']);

it('aceita o título sem acento', function () {
    $s = new CriteriosAvaliacaoService;
    expect($s->elementos('Mini Dragao'))->toBe($s->elementos('Mini Dragão'));
});

it('recusa etapas ou modelos desconhecidos', function ($titulo, $etapa) {
    expect(fn () => (new CriteriosAvaliacaoService)->prepararContexto($titulo, 'Iniciante', $etapa))
        ->toThrow(InvalidArgumentException::class);
})->with([['Gatinho Sentado', 'Inexistente'], ['Dinossauro Azul', 'Moldada']]);

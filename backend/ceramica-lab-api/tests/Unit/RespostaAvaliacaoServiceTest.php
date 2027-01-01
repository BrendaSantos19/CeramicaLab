<?php

use App\Services\CriteriosAvaliacaoService;
use App\Services\RespostaAvaliacaoService;

beforeEach(function () {
    $this->c = new CriteriosAvaliacaoService;
    $this->r = new RespostaAvaliacaoService($this->c);
    $this->dados = ['estado' => 'avaliada', 'criterios' => ['semelhanca' => 90, 'proporcoes' => 80, 'elementos' => 85, 'unioes' => 75], 'feedback' => 'Boa forma.', 'melhoria' => 'Alisa a base.'];
});

it('valida o esquema e calcula a média ponderada da etapa', function ($etapa, $nota) {
    $formato = $this->r->formato($etapa)['json_schema'];
    $schema = $formato['schema'];
    $props = $schema['properties'];
    $chaves = array_keys($this->c->criterios($etapa));
    expect($formato['strict'])->toBeTrue()
        ->and($schema['additionalProperties'])->toBeFalse()
        ->and($schema['required'])->toBe(array_keys($props))
        ->and($props['criterios']['required'])->toBe($chaves)
        ->and($props['criterios']['additionalProperties'])->toBeFalse()
        ->and($props['estado']['enum'])->toContain('fotografia_adicional');
    $d = $this->dados;
    $d['criterios'] = array_combine($chaves, [90, 80, 85, 75]);
    expect($this->r->percentagem($d, $etapa))->toBe($nota);
    foreach ([0, 49, 50, 100] as $n) {
        $d['criterios'] = array_fill_keys($chaves, $n);
        expect($this->r->percentagem($d, $etapa))->toBe((float) $n);
    }
})->with([['Moldada', 84.0], ['Seca_Lixada', 83.5], ['Finalizada', 83.25]]);

it('não atribui notas a pedidos de nova vista, substituição ou objeto incorreto', function ($estado) {
    $d = $this->dados;
    $d['estado'] = $estado;
    expect(fn () => $this->r->percentagem($d, 'Moldada'))->toThrow(RuntimeException::class);
    $d['criterios'] = array_fill_keys(array_keys($d['criterios']), null);
    expect($this->r->percentagem($d, 'Moldada'))->toBeNull();
})->with(['fotografia_adicional', 'modelo_incorreto', 'nova_fotografia']);

it('recusa notas inválidas', function ($nota) {
    $d = $this->dados;
    $d['criterios']['unioes'] = $nota;
    expect(fn () => $this->r->percentagem($d, 'Moldada'))->toThrow(RuntimeException::class);
})->with([[-1], [101], [3.5], ['80'], [true], [null]]);

it('recusa campos ou textos inválidos', function ($erro) {
    $d = $this->dados;
    match ($erro) {
        'estado' => $d['estado'] = 'aprovado',
        'extra' => $d['pontos'] = 999,
        'feedback' => $d['feedback'] = str_repeat('á', 501),
        'melhoria' => $d['melhoria'] = str_repeat('á', 301),
        'vazio' => $d['feedback'] = ' ',
        'falta' => array_pop($d),
        'criterio' => array_pop($d['criterios']),
        'mais' => $d['criterios']['cor'] = 90,
    };
    expect(fn () => $this->r->validar(json_encode($d), 'Moldada'))->toThrow(RuntimeException::class);
})->with(['estado', 'extra', 'feedback', 'melhoria', 'vazio', 'falta', 'criterio', 'mais']);

it('recusa JSON incorreto ou critérios de outra etapa', function () {
    expect(fn () => $this->r->validar('{', 'Moldada'))->toThrow(RuntimeException::class);
    expect(fn () => $this->r->percentagem($this->dados, 'Finalizada'))->toThrow(RuntimeException::class);
});

it('só usa o acabamento na etapa final', function ($codigo) {
    $texto = $this->c->prepararContexto('Mini Dragão', 'Avançado', 'Finalizada', $codigo);
    expect($texto)->toContain('Acabamento escolhido: '.CriteriosAvaliacaoService::ACABAMENTOS[$codigo]);
    expect(fn () => $this->c->prepararContexto('Mini Dragão', 'Avançado', 'Moldada', $codigo))->toThrow(InvalidArgumentException::class);
})->with(array_keys(CriteriosAvaliacaoService::ACABAMENTOS));

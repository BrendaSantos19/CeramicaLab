<?php

use App\Services\AzureOpenAIService;
use App\Services\SugestaoPrecoService;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    config(['services.azure_openai.enabled' => true]);
    $this->mock(AzureOpenAIService::class);
});

it('não consulta a IA desativada mesmo com sugestão em cache', function () {
    $ia = app(AzureOpenAIService::class);
    $ia->shouldReceive('conversar')->once()->withArgs(function ($id, $mensagens) {
        $entrada = json_decode($mensagens[1]['content'], true);

        return $id === 1 && count($mensagens) === 2 &&
            array_keys($entrada) === ['titulo', 'dificuldade', 'materiais', 'portes', 'custo_total'] &&
            $entrada['custo_total'] === 8.7 && ! str_contains(json_encode($mensagens), 'privado');
    })->andReturn(['mensagem' => '{"preco_sugerido":18,"justificacao":" Margem pelo trabalho. "}', 'tokens_total' => 100]);
    $s = app(SugestaoPrecoService::class);
    $args = [1, 'Gatinho', 'Iniciante', 5.20, 3.50, 'privado'];
    expect($s->sugerir(...$args))->toBe(['custo_total' => 8.7, 'preco_sugerido' => 18.0, 'justificacao' => 'Margem pelo trabalho.', 'tokens_total' => 100]);
    expect($s->sugerir(...$args)['tokens_total'])->toBe(0);
    config(['services.azure_openai.enabled' => false]);
    expect(fn () => $s->sugerir(...$args))->toThrow(RuntimeException::class, 'O serviço de IA está desativado.');
});

it('rejeita custos inválidos antes da chamada', function ($custo) {
    app(AzureOpenAIService::class)->shouldNotReceive('conversar');
    app(SugestaoPrecoService::class)->sugerir(1, 'Peça', 'Iniciante', $custo, 1);
})->with([-1, INF, NAN, 0.001, 10000000])->throws(InvalidArgumentException::class);

it('rejeita respostas inválidas e não as reutiliza', function ($json) {
    app(AzureOpenAIService::class)->shouldReceive('conversar')->twice()->andReturn(['mensagem' => $json]);
    $s = app(SugestaoPrecoService::class);
    for ($i = 0; $i < 2; $i++) {
        expect(fn () => $s->sugerir(1, 'Gato', 'Iniciante', 5, 3.50))->toThrow(RuntimeException::class, 'Não foi possível obter uma sugestão válida.');
    }
})->with(['erro', 'null', '{}', '{"preco_sugerido":8.49,"justificacao":"x"}', '{"preco_sugerido":"10","justificacao":"x"}', '{"preco_sugerido":9.991,"justificacao":"x"}', '{"preco_sugerido":10,"justificacao":"  "}', json_encode(['preco_sugerido' => 10, 'justificacao' => str_repeat('a', 401)])]);

it('separa contas e custos e expira após quinze minutos', function () {
    app(AzureOpenAIService::class)->shouldReceive('conversar')->times(4)->andReturn(['mensagem' => '{"preco_sugerido":20,"justificacao":"Ok"}']);
    $s = app(SugestaoPrecoService::class);
    foreach ([[1, 1], [1, 1], [2, 1], [1, 2]] as [$id,$portes]) {
        $s->sugerir($id, 'Gato', 'Iniciante', 5, $portes);
    }
    $this->travel(16)->minutes();
    expect($s->sugerir(1, 'Gato', 'Iniciante', 5, 1)['preco_sugerido'])->toBe(20.0);
});

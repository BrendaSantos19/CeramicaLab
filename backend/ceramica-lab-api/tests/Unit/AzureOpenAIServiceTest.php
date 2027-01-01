<?php

use App\Services\AzureOpenAIService;
use App\Services\ConsumoIAService;
use App\Services\ImagemIAService;
use App\Services\ReferenciaModeloService;
use App\Services\RespostaAvaliacaoService;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    Http::preventStrayRequests();
    config(['uploads.ca' => null, 'services.azure_openai' => [
        'enabled' => true,
        'endpoint' => 'https://ceramica-teste.services.ai.azure.com/',
        'key' => 'chave-ficticia',
        'deployment' => 'teste-gpt',
        'timeout' => 45,
        'max_tokens' => 500,
        'chat_daily_limit' => 30,
        'image_daily_limit' => 15,
        'global_daily_limit' => 150,
        'token_daily_limit' => 100000,
    ]]);
});

function servicoAzureEmTeste(): AzureOpenAIService
{
    return app(AzureOpenAIService::class);
}

function mensagensAzureEmTeste(): array
{
    return [
        ['role' => 'system', 'content' => 'Responde em português.'],
        ['role' => 'user', 'content' => 'Como moldar?'],
    ];
}

it('bloqueia pedidos antes de contactar o Azure', function ($campo, $valor, $erro) {
    Http::fake();
    config(["services.azure_openai.$campo" => $valor]);
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))
        ->toThrow(RuntimeException::class, $erro);
    Http::assertNothingSent();
})->with([
    ['enabled', false, 'O serviço de IA está desativado.'],
    ['endpoint', '', 'O serviço de IA não está configurado.'],
    ['key', '   ', 'O serviço de IA não está configurado.'],
    ['deployment', null, 'O serviço de IA não está configurado.'],
]);

it('envia o pedido v1 e devolve texto e utilização', function () {
    Http::fake(['https://ceramica-teste.services.ai.azure.com/openai/v1/chat/completions' => Http::response([
        'choices' => [['message' => ['content' => "  Molda a peça.\n"]]],
        'usage' => ['prompt_tokens' => 31, 'completion_tokens' => 9, 'total_tokens' => 40],
    ])]);

    expect(servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))->toBe([
        'mensagem' => 'Molda a peça.',
        'tokens_entrada' => 31,
        'tokens_saida' => 9,
        'tokens_total' => 40,
    ]);
    Http::assertSentCount(1);
    Http::assertSent(fn (Request $r) => $r->method() === 'POST'
        && $r->hasHeader('api-key', 'chave-ficticia')
        && $r->hasHeader('Accept', 'application/json')
        && $r->data() === [
            'model' => 'teste-gpt',
            'messages' => mensagensAzureEmTeste(),
            'max_completion_tokens' => 500,
        ]);
});

it('distingue utilização desconhecida de zero tokens', function () {
    Http::fake(['*' => Http::response(['choices' => [['message' => ['content' => 'Olá']]]])]);
    $resultado = servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste());
    expect($resultado['tokens_entrada'])->toBeNull()
        ->and($resultado['tokens_saida'])->toBeNull()
        ->and($resultado['tokens_total'])->toBeNull();
});

it('não expõe erros internos nem repete pedidos', function ($status, $erro) {
    Http::fake(['*' => Http::response(['error' => 'detalhe privado'], $status)]);
    try {
        servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste());
        $this->fail('A resposta deveria ser recusada.');
    } catch (RuntimeException $e) {
        expect($e->getMessage())->toBe($erro);
    }
    Http::assertSentCount(1);
})->with([
    [302, 'Resposta inesperada do serviço de IA.'],
    [400, 'Pedido inválido para o serviço de IA.'],
    [401, 'Falha de autenticação ou autorização da IA.'],
    [403, 'Falha de autenticação ou autorização da IA.'],
    [404, 'Implantação da IA não encontrada.'],
    [429, 'Limite de utilização da IA atingido.'],
    [503, 'Serviço de IA temporariamente indisponível.'],
]);

it('recusa respostas sem texto válido', function ($corpo) {
    Http::fake(['*' => Http::response($corpo)]);
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))
        ->toThrow(RuntimeException::class, 'A IA não devolveu uma resposta válida.');
})->with([
    ['json inválido'],
    [[]],
    [['choices' => [['message' => ['content' => '  ']]]]],
    [['choices' => [['message' => ['content' => 42]]]]],
]);

it('trata falhas de ligação sem revelar detalhes', function () {
    Http::fake(['*' => Http::failedConnection()]);
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))
        ->toThrow(RuntimeException::class, 'Não foi possível estabelecer ligação com a IA.');
});

it('rejeita destinos inseguros sem enviar a chave', function ($url) {
    Http::fake();
    config(['services.azure_openai.endpoint' => $url]);
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))->toThrow(RuntimeException::class);
    Http::assertNothingSent();
})->with(['http://teste.openai.azure.com', 'https://teste.openai.azure.com.exemplo.invalid']);

it('mantém a instrução e as dez últimas mensagens incluindo a atual', function () {
    Http::fake(['*' => Http::response(['choices' => [['message' => ['content' => 'Sim']]]])]);
    $historico = [mensagensAzureEmTeste()[0]];
    foreach (range(1, 13) as $i) {
        $historico[] = ['role' => $i % 2 ? 'user' : 'assistant', 'content' => "Mensagem $i"];
    }
    servicoAzureEmTeste()->conversar(1, $historico);
    Http::assertSent(fn (Request $r) => $r['messages'] === [$historico[0], ...array_slice($historico, -10)]);
});

it('bloqueia dados inválidos antes da reserva', function ($id, $mensagens) {
    Http::fake();
    expect(fn () => servicoAzureEmTeste()->conversar($id, $mensagens))->toThrow(InvalidArgumentException::class);
    Http::assertNothingSent();
    expect(cache()->store('array')->get('ia:'.now('Europe/Lisbon')->toDateString().':global'))->toBeNull();
})->with([
    [0, [['role' => 'user', 'content' => 'Olá']]],
    [1, []],
    [1, [['role' => 'user', 'content' => ' ']]],
    [1, [['role' => 'user', 'content' => str_repeat('ç', 1001)]]],
    [1, [['role' => 'user', 'content' => [['type' => 'image_url']]]]],
    [1, [['role' => 'assistant', 'content' => 'Olá']]],
]);

it('conta a tentativa que falhou e impede o segundo envio', function () {
    Http::fake(['*' => Http::response([], 429)]);
    config(['services.azure_openai.chat_daily_limit' => 1]);
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))->toThrow(RuntimeException::class, 'Limite de utilização da IA atingido.');
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))->toThrow(RuntimeException::class, 'Atingiste o teu limite diário');
    Http::assertSentCount(1);
});

it('separa utilizadores e tipos mas partilha o limite global', function () {
    config(['services.azure_openai.chat_daily_limit' => 1, 'services.azure_openai.image_daily_limit' => 1, 'services.azure_openai.global_daily_limit' => 3]);
    $servico = app(ConsumoIAService::class);
    $servico->reservar(1, 'chat');
    $servico->reservar(1, 'imagem');
    expect(fn () => $servico->reservar(1, 'imagem'))->toThrow(RuntimeException::class, 'Atingiste');
    $servico->reservar(2, 'chat');
    expect(fn () => $servico->reservar(3, 'chat'))->toThrow(RuntimeException::class, 'O limite diário de IA da aplicação');
});

it('reinicia à meia-noite de Lisboa mesmo com horário de verão', function () {
    config(['services.azure_openai.chat_daily_limit' => 1]);
    $servico = app(ConsumoIAService::class);
    $this->travelTo(now('UTC')->setDate(2026, 7, 3)->setTime(22, 59, 50));
    $servico->reservar(1, 'chat');
    expect(fn () => $servico->reservar(1, 'chat'))->toThrow(RuntimeException::class);
    $this->travel(15)->seconds();
    $servico->reservar(1, 'chat');
    $this->travelBack();
});

it('reserva entrada e saída e bloqueia antes de enviar em excesso', function () {
    config(['services.azure_openai.token_daily_limit' => 1000]);
    Http::fake(['*' => Http::response(['choices' => [['message' => ['content' => 'OK']]]])]);
    servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste());
    expect(fn () => servicoAzureEmTeste()->conversar(2, mensagensAzureEmTeste()))->toThrow(RuntimeException::class, 'O limite diário de tokens');
    Http::assertSentCount(1);
});

it('usa o ficheiro CA local sem permitir desligar TLS', function ($ca, $esperado) {
    config(['uploads.ca' => $ca]);
    Http::fake(function (Request $pedido, array $opcoes) use ($esperado) {
        expect($opcoes['verify'])->toBe($esperado);

        return Http::response(['choices' => [['message' => ['content' => 'OK']]]]);
    });
    servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste());
    Http::assertSentCount(1);
})->with([[__FILE__, __FILE__], [false, true], [true, true]]);

it('recusa ficheiro CA inexistente antes de reservar quota', function () {
    config(['uploads.ca' => __DIR__.'/inexistente.pem']);
    Http::fake();
    expect(fn () => servicoAzureEmTeste()->conversar(1, mensagensAzureEmTeste()))
        ->toThrow(RuntimeException::class, 'Ficheiro de certificados do Azure indisponível.');
    Http::assertNothingSent();
    expect(cache()->store('array')->get('ia:'.now('Europe/Lisbon')->toDateString().':global'))->toBeNull();
});

it('envia o esquema no topo do pedido visual sem campos numéricos', function () {
    $dados = [
        'estado' => 'avaliada',
        'criterios' => ['semelhanca' => 90, 'superficie' => 80, 'acabamento' => 85, 'criatividade' => 75],
        'feedback' => 'Boa forma.',
        'melhoria' => 'Alisa a base.',
    ];
    Http::fake(['https://ceramica-teste.services.ai.azure.com/openai/v1/chat/completions' => Http::response([
        'choices' => [['finish_reason' => 'stop', 'message' => ['content' => json_encode($dados)]]],
        'usage' => ['total_tokens' => 123],
    ])]);
    $imagem = ['data_url' => 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg=='];
    $resposta = servicoAzureEmTeste()->avaliarFotografia(1, 'Gatinho Sentado', 'Iniciante', 'Finalizada', $imagem, 'natural');
    expect($resposta['percentagem'])->toBe(83.25)
        ->and($resposta['tokens_total'])->toBe(123);
    Http::assertSentCount(1);
    Http::assertSent(fn (Request $r) => ! array_key_exists(0, $r->data())
        && $r['response_format'] === app(RespostaAvaliacaoService::class)->formato('Finalizada')
        && $r['messages'][1]['content'][1]['image_url']['url'] === $imagem['data_url']);
});

it('distingue a peça da referência usando um único pedido visual', function () {
    $imagem = app(ImagemIAService::class)->prepararConteudo(
        base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', true), 'image/png'
    );
    $ref = app(ReferenciaModeloService::class)->obter('Gatinho Sentado');
    expect($ref['data_url'])->not->toBe($imagem['data_url']);
    $dados = [
        'estado' => 'fotografia_adicional',
        'criterios' => ['semelhanca' => null, 'superficie' => null, 'acabamento' => null, 'criatividade' => null],
        'feedback' => 'A cauda está parcialmente oculta.',
        'melhoria' => 'Mostra o lado direito.',
    ];
    Http::fake(['https://ceramica-teste.services.ai.azure.com/openai/v1/chat/completions' => Http::response([
        'choices' => [['finish_reason' => 'stop', 'message' => ['content' => json_encode($dados)]]],
        'usage' => ['total_tokens' => 123],
    ])]);
    $r = servicoAzureEmTeste()->avaliarFotografia(1, 'Gatinho Sentado', 'Iniciante', 'Finalizada', $imagem, 'pintura', comparar: true);
    expect($r['percentagem'])->toBeNull()
        ->and($r['avaliacao']['estado'])->toBe('fotografia_adicional');
    Http::assertSentCount(1);
    Http::assertSent(function (Request $pedido) use ($imagem, $ref) {
        $partes = $pedido['messages'][1]['content'];

        return count($partes) === 4
            && str_contains($partes[0]['text'], 'Imagem A')
            && $partes[1]['image_url']['url'] === $imagem['data_url']
            && str_contains($partes[2]['text'], 'Imagem B')
            && $partes[3]['image_url']['url'] === $ref['data_url']
            && $pedido['response_format']['type'] === 'json_schema';
    });
});

it('envia A, B e C sem pedir uma terceira vista', function () {
    $a = app(ImagemIAService::class)->prepararConteudo(
        base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', true), 'image/png'
    );
    $b = app(ReferenciaModeloService::class)->obter('Gatinho Sentado');
    $c = ['data_url' => 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg=='];
    $d = [
        'estado' => 'fotografia_adicional',
        'criterios' => ['semelhanca' => null, 'superficie' => null, 'acabamento' => null, 'criatividade' => null],
        'feedback' => 'Falta uma vista.', 'melhoria' => 'Mostra a lateral.',
    ];
    Http::fake(['https://ceramica-teste.services.ai.azure.com/openai/v1/chat/completions' => Http::response([
        'choices' => [['finish_reason' => 'stop', 'message' => ['content' => json_encode($d)]]],
        'usage' => ['total_tokens' => 123],
    ])]);
    $r = servicoAzureEmTeste()->avaliarFotografia(1, 'Gatinho Sentado', 'Iniciante', 'Finalizada', $a, 'natural', comparar: true, adicional: $c);
    expect($r['avaliacao']['estado'])->toBe('nova_fotografia')
        ->and($r['percentagem'])->toBeNull();
    Http::assertSentCount(1);
    Http::assertSent(function (Request $pedido) use ($a, $b, $c) {
        $p = $pedido['messages'][1]['content'];

        return count($p) === 6 && $p[1]['image_url']['url'] === $a['data_url']
            && $p[3]['image_url']['url'] === $b['data_url']
            && $p[5]['image_url']['url'] === $c['data_url'];
    });
});

it('recusa duas fotografias idênticas antes do pedido', function () {
    Http::fake();
    $a = app(ImagemIAService::class)->prepararConteudo(
        base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=', true), 'image/png'
    );
    expect(fn () => servicoAzureEmTeste()->avaliarFotografia(1, 'Gatinho Sentado', 'Iniciante', 'Moldada', $a, comparar: true, adicional: $a))
        ->toThrow(InvalidArgumentException::class, 'Escolhe uma fotografia diferente.');
    Http::assertNothingSent();
});

<?php

use App\Services\ImagemIAService;
use App\Services\ImagemStorage;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    Http::preventStrayRequests();
    config(['database.default' => 'imagens', 'database.connections' => [
        'imagens' => ['driver' => 'sqlite', 'database' => ':memory:', 'prefix' => ''],
    ]]);
    DB::statement('CREATE TABLE upload (id INTEGER PRIMARY KEY, tipo_upload TEXT, caminho TEXT, mime_type TEXT, tamanho_bytes INTEGER)');
    $this->storage = Mockery::mock(ImagemStorage::class);
    $this->servico = new ImagemIAService($this->storage);
    $this->png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIW2P4//8/AwAI/AL+KDvqeAAAAABJRU5ErkJggg==', true);
    $this->registo = ['id' => 1, 'tipo_upload' => 'etapa', 'caminho' => 'local/12/12345678-1234-4321-8123-123456789abc.png', 'mime_type' => 'image/png', 'tamanho_bytes' => strlen($this->png)];
});

afterEach(function () {
    Http::assertNothingSent();
});

it('prepara a etapa do autor sem divulgar o caminho', function ($driver) {
    $path = str_replace('local/', $driver.'/', $this->registo['caminho']);
    DB::table('upload')->insert(['caminho' => $path] + $this->registo);
    $this->storage->shouldReceive('ler')->once()->with($path)->andReturn($this->png);
    $imagem = $this->servico->preparar(12, 1);
    expect($imagem)->toMatchArray(['mime' => 'image/png', 'largura' => 1, 'altura' => 1, 'tamanho_bytes' => strlen($this->png)]);
    $texto = str_repeat('á', 4000);
    $pedido = $this->servico->criarMensagem($texto, $imagem);
    expect($pedido)->toBe(['role' => 'user', 'content' => [
        ['type' => 'text', 'text' => $texto],
        ['type' => 'image_url', 'image_url' => ['url' => 'data:image/png;base64,'.base64_encode($this->png), 'detail' => 'low']],
    ]]);
})->with(['local', 'azure']);

it('recusa antes de ler o ficheiro', function ($alteracoes, $autor, $id) {
    DB::table('upload')->insert($alteracoes + $this->registo);
    $this->storage->shouldNotReceive('ler');
    expect(fn () => $this->servico->preparar($autor, $id))->toThrow(RuntimeException::class);
})->with([
    'outra conta' => [[], 1, 1], 'inexistente' => [[], 12, 2],
    'perfil' => [['tipo_upload' => 'perfil'], 12, 1],
    'publicação' => [['tipo_upload' => 'publicacao'], 12, 1],
    'produto' => [['tipo_upload' => 'produto'], 12, 1],
    'caminho inválido' => [['caminho' => 'local/12/../foto.png'], 12, 1],
    'formato' => [['mime_type' => 'application/pdf'], 12, 1],
    'vazio' => [['tamanho_bytes' => 0], 12, 1],
    'excessivo' => [['tamanho_bytes' => 2097153], 12, 1],
]);

it('deteta uma leitura incompleta', function () {
    DB::table('upload')->insert($this->registo);
    $this->storage->shouldReceive('ler')->once()->andReturn(substr($this->png, 0, -1));
    expect(fn () => $this->servico->preparar(12, 1))->toThrow(RuntimeException::class, 'O tamanho recebido');
});

it('recusa conteúdo impróprio', function ($caso) {
    [$bytes,$mime] = match ($caso) {
        'vazio' => ['', 'image/jpeg'],
        'tamanho' => [str_repeat('A', 2097153), 'image/jpeg'],
        'texto' => ['Texto', 'image/png'],
        'pdf' => [$this->png, 'application/pdf'],
        'mime' => [$this->png, 'image/jpeg'],
        'largura' => [substr_replace($this->png, pack('N', 8193), 16, 4), 'image/png'],
        'altura' => [substr_replace($this->png, pack('N', 8193), 20, 4), 'image/png'],
    };
    expect(fn () => $this->servico->prepararConteudo($bytes, $mime))->toThrow(RuntimeException::class);
})->with(['vazio', 'tamanho', 'texto', 'pdf', 'mime', 'largura', 'altura']);

it('recusa instruções inválidas', function ($texto) {
    $img = $this->servico->prepararConteudo($this->png, 'image/png');
    expect(fn () => $this->servico->criarMensagem($texto, $img))->toThrow(RuntimeException::class, 'As instruções');
})->with(['   ', str_repeat('a', 4001), "\xff"]);

it('recusa uma mensagem com imagem adulterada', function ($url) {
    expect(fn () => $this->servico->criarMensagem('Avalia', ['data_url' => $url]))->toThrow(RuntimeException::class);
})->with([[null], ['https://example.org/a.jpg'], ['data:image/png;base64,%%%'], ['data:image/png;base64,VGV4dG8='], ['data:image/png;base64,'.str_repeat('A',2800000)]]);

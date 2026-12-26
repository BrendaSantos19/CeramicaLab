<?php

use App\Models\Utilizador;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    config(['database.default' => 'isolada', 'database.connections' => [
        'isolada' => ['driver' => 'sqlite', 'database' => ':memory:', 'prefix' => ''],
    ]]);
    expect(DB::connection()->getDatabaseName())->toBe(':memory:');
    DB::unprepared("CREATE TABLE notificacao (id INTEGER PRIMARY KEY, utilizador_id INTEGER, remetente_id INTEGER, tipo TEXT, mensagem TEXT, lida INTEGER, data_criacao TEXT);
        INSERT INTO notificacao VALUES
        (1,1,2,'gosto','Primeira',0,'2026-01-01 10:00:00'),
        (2,1,2,'gosto','Segunda',1,'2026-01-02 10:00:00'),
        (3,2,1,'gosto','Outra conta',0,'2026-01-03 10:00:00'),
        (4,1,2,'gosto','Terceira',0,'2026-01-02 10:00:00');");
    Sanctum::actingAs((new Utilizador)->forceFill(['id' => 1, 'estado_conta' => 'ativo', 'perfil' => 'artista']));
});

it('lista apenas as próprias por data e id sem as marcar', function () {
    $this->getJson('/api/notificacoes?utilizador_id=2')->assertUnprocessable();
    $this->getJson('/api/notificacoes')->assertOk()->assertJsonCount(3, 'data')
        ->assertJsonPath('data.0.id', 4)->assertJsonPath('data.0.lida', false)
        ->assertJsonPath('data.1.id', 2)->assertJsonPath('data.2.id', 1);
    $this->getJson('/api/notificacoes/nao-lidas')->assertExactJson(['nao_lidas' => 2]);
});

it('marca uma vez e atualiza o contador', function () {
    foreach ([1, 2] as $tentativa) {
        $this->patchJson('/api/notificacoes/1/ler')->assertOk()->assertJsonPath('lida', true);
    }
    $this->getJson('/api/notificacoes/nao-lidas')->assertJsonPath('nao_lidas', 1);
});

it('impede leitura de outra conta e de ids inexistentes', function () {
    $this->patchJson('/api/notificacoes/3/ler')->assertNotFound();
    $this->patchJson('/api/notificacoes/999/ler')->assertNotFound();
    $this->assertDatabaseHas('notificacao', ['id' => 3, 'lida' => 0]);
});

it('marca apenas as próprias e permite repetir', function () {
    $this->patchJson('/api/notificacoes/ler-todas', ['utilizador_id' => 2])->assertUnprocessable();
    $this->patchJson('/api/notificacoes/ler-todas')->assertJsonPath('atualizadas', 2);
    $this->patchJson('/api/notificacoes/ler-todas')->assertJsonPath('atualizadas', 0);
    $this->assertDatabaseHas('notificacao', ['id' => 3, 'lida' => 0]);
    $this->getJson('/api/notificacoes/nao-lidas')->assertJsonPath('nao_lidas', 0);
});

it('valida a página e separa os resultados', function () {
    $this->getJson('/api/notificacoes?page=0')->assertUnprocessable();
    $this->getJson('/api/notificacoes?page=2')->assertOk()->assertJsonCount(0,'data');
});

<?php

use App\Services\AvaliacaoService;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    app()->bind(\App\Services\AvaliacaoService::class, \Tests\AvaliacaoFixa::class);
    // Sem RefreshDatabase. Nenhum acesso à ligação do projeto.
    config(['database.default' => 'percurso', 'database.connections' => [
        'percurso' => ['driver' => 'sqlite', 'database' => ':memory:', 'prefix' => ''],
    ]]);
    expect(DB::connection()->getDatabaseName())->toBe(':memory:');
    DB::connection()->getPdo()->exec(<<<'SQL'
        CREATE TABLE utilizador (id INTEGER PRIMARY KEY, nivel_id INTEGER, pontuacao_total INTEGER, estado_conta TEXT);
        CREATE TABLE modelo (id INTEGER PRIMARY KEY, pontuacao_maxima INTEGER);
        CREATE TABLE upload (id INTEGER PRIMARY KEY, tipo_upload TEXT);
        CREATE TABLE utilizador_submissao (id INTEGER PRIMARY KEY, utilizador_id INTEGER, modelo_id INTEGER,
            estado_geral TEXT, pontuacao_final INTEGER, percentagem_conclusao REAL, data_submissao TEXT);
        CREATE TABLE submissao_etapa (id INTEGER PRIMARY KEY, submissao_id INTEGER, upload_id INTEGER,
            tipo_etapa TEXT, pontos INTEGER, feedback TEXT, data_avaliacao TEXT, UNIQUE(submissao_id,tipo_etapa));
        CREATE TABLE nivel (id INTEGER PRIMARY KEY, nome TEXT, pontuacao_minima INTEGER, pontuacao_maxima INTEGER, ordem INTEGER);
        CREATE TABLE medalha (id INTEGER PRIMARY KEY, nome TEXT, score_necessario INTEGER);
        CREATE TABLE utilizador_medalha (id INTEGER PRIMARY KEY, utilizador_id INTEGER, medalha_id INTEGER,
            data_atribuicao TEXT, UNIQUE(utilizador_id,medalha_id));
        INSERT INTO utilizador VALUES (1,1,0,'ativo'), (2,1,0,'banido');
        INSERT INTO modelo VALUES (1,90);
        ALTER TABLE modelo ADD COLUMN nivel_id INTEGER DEFAULT 1;
        CREATE TABLE chat_conversa(id INTEGER PRIMARY KEY, utilizador_id INTEGER, submissao_id INTEGER, data_criacao TEXT);
        INSERT INTO upload VALUES (1,'etapa'),(2,'etapa'),(3,'etapa'),(4,'perfil');
        INSERT INTO nivel VALUES (1,'Iniciante',0,499,1),(2,'Intermedio',500,1499,2),
            (3,'Avancado',1500,2999,3),(4,'Especialista',3000,NULL,4);
        INSERT INTO medalha VALUES (1,'Primeira Peca',50),(2,'Artista Bronze',500),
            (3,'Artista Prata',1500),(4,'Artista Ouro',3000);
        ALTER TABLE utilizador ADD COLUMN perfil TEXT DEFAULT 'artista';
        INSERT INTO upload VALUES (5,'publicacao'),(6,'produto');
        ALTER TABLE upload ADD COLUMN caminho TEXT;
        ALTER TABLE upload ADD COLUMN mime_type TEXT;
        ALTER TABLE upload ADD COLUMN tamanho_bytes INTEGER;
        ALTER TABLE upload ADD COLUMN data_upload TEXT;
        ALTER TABLE utilizador ADD COLUMN upload_id INTEGER;
        UPDATE upload SET caminho='local/1/'||id||'.png';
        SQL);
    (require database_path('migrations/2026_12_02_210227_create_personal_access_tokens_table.php'))->up();
    $this->entrar = function (int $id) {
        auth()->forgetGuards();
        $token = \App\Models\Utilizador::findOrFail($id)->createToken('teste')->plainTextToken;
        $this->withToken($token);
    };
    ($this->entrar)(1);
    $this->nova = fn () => $this->postJson('/api/submissoes', ['utilizador_id' => 1, 'modelo_id' => 1])
        ->assertCreated()->json('data.id');
    $this->etapa = fn ($i, $id = 1, $upload = null) => $this->postJson('/api/etapas', [
        'submissao_id' => $id, 'tipo_etapa' => AvaliacaoService::ETAPAS[$i] ?? 'Outra', 'upload_id' => $upload ?? $i + 1,
    ]);
});

it('distribui o máximo sem perder pontos', function ($max, $limites) {
    $service = new AvaliacaoService;
    expect(array_map(fn ($tipo) => $service->limite($tipo, $max), AvaliacaoService::ETAPAS))->toBe($limites);
})->with([[90, [27, 27, 36]], [120, [36, 36, 48]], [180, [54, 54, 72]], [250, [75, 75, 100]], [91, [27, 27, 37]]]);

it('rejeita pedidos inválidos e etapas repetidas ou fora de ordem', function () {
    $this->postJson('/api/submissoes', ['utilizador_id' => 2, 'modelo_id' => 1])->assertStatus(422);
    ($this->nova)();
    ($this->etapa)(3, 1, 1)->assertStatus(422);
    ($this->etapa)(0, 1, 4)->assertStatus(422);
    ($this->etapa)(2)->assertStatus(409);
    ($this->etapa)(0)->assertCreated()->assertJsonPath('percentagem_conclusao', 33.33);
    ($this->etapa)(0)->assertStatus(409);
    ($this->etapa)(2)->assertStatus(409);
    expect(DB::table('submissao_etapa')->count())->toBe(1);
});

it('atribui pontos e medalhas apenas uma vez por conclusão', function ($inicio, $nivel, $quantidade) {
    DB::table('utilizador')->where('id', 1)->update(['pontuacao_total' => $inicio, 'nivel_id' => $quantidade - 1]);
    ($this->nova)();
    ($this->etapa)(0)->assertCreated()->assertJsonPath('avaliacao_simulada', false);
    ($this->etapa)(1)->assertCreated()->assertJsonPath('percentagem_conclusao', 66.67);
    expect(DB::table('utilizador_medalha')->count())->toBe(0);
    ($this->etapa)(2)->assertCreated()->assertJsonPath('pontuacao_final', 73)
        ->assertJsonPath('pontuacao_total', $inicio + 73)->assertJsonPath('nivel', $nivel)
        ->assertJsonPath('subiu_nivel', true)->assertJsonCount($quantidade, 'novas_medalhas');
    ($this->etapa)(2)->assertStatus(409);
    expect(DB::table('utilizador')->where('id', 1)->value('pontuacao_total'))->toBe($inicio + 73);
    $id = ($this->nova)();
    foreach ([0, 1, 2] as $i) {
        $res = ($this->etapa)($i, $id)->assertCreated();
    }
    $res->assertJsonPath('repeticao', true)->assertJsonPath('pontuacao_final', 0);
    $autor = DB::table('utilizador')->find(1);
    expect($autor->pontuacao_total)->toBe($inicio + 73)
        ->and(DB::table('nivel')->find($autor->nivel_id)->nome)->toBe($nivel)
        ->and(DB::table('utilizador_medalha')->count())->toBe($quantidade)
        ->and(DB::table('chat_conversa')->count())->toBe(1);
})->with([[427, 'Intermedio', 2], [1427, 'Avancado', 3], [2927, 'Especialista', 4]]);

it('desbloqueia a primeira peça abaixo de 50 pontos', function () {
    DB::table('modelo')->update(['pontuacao_maxima' => 30]);
    ($this->nova)();
    ($this->etapa)(0)->assertCreated();
    ($this->etapa)(1)->assertCreated();
    ($this->etapa)(2)->assertCreated()->assertJsonPath('novas_medalhas', ['Primeira Peca']);
});

it('reverte toda a conclusão se a medalha falhar', function () {
    ($this->nova)();
    ($this->etapa)(0)->assertCreated();
    ($this->etapa)(1)->assertCreated();
    DB::statement("CREATE TRIGGER falha BEFORE INSERT ON utilizador_medalha BEGIN SELECT RAISE(ABORT,'falha teste'); END");
    ($this->etapa)(2)->assertStatus(500);
    expect(DB::table('submissao_etapa')->count())->toBe(2)
        ->and(DB::table('utilizador_submissao')->value('percentagem_conclusao'))->toBe(66.67)
        ->and(DB::table('utilizador')->where('id', 1)->value('pontuacao_total'))->toBe(0);
});

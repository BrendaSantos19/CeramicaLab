<?php

use App\Models\Utilizador;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    // Sem RefreshDatabase. Nenhum acesso à ligação do projeto.
    config(['database.default' => 'rotas', 'database.connections' => [
        'rotas' => ['driver' => 'sqlite', 'database' => ':memory:', 'prefix' => ''],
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
        INSERT INTO upload VALUES (1,'etapa'),(2,'etapa'),(3,'etapa'),(4,'perfil');
        INSERT INTO nivel VALUES (1,'Iniciante',0,499,1),(2,'Intermedio',500,1499,2),
            (3,'Avancado',1500,2999,3),(4,'Especialista',3000,NULL,4);
        INSERT INTO medalha VALUES (1,'Primeira Peca',50),(2,'Artista Bronze',500),
            (3,'Artista Prata',1500),(4,'Artista Ouro',3000);
        ALTER TABLE utilizador ADD COLUMN nome TEXT;
        ALTER TABLE utilizador ADD COLUMN email TEXT;
        CREATE UNIQUE INDEX uq_email ON utilizador(email);
        UPDATE utilizador SET nome='Teste', email='teste'||id||'@example.org', estado_conta='ativo';
        ALTER TABLE modelo ADD COLUMN titulo TEXT;
        ALTER TABLE modelo ADD COLUMN tema_id INTEGER;
        ALTER TABLE modelo ADD COLUMN nivel_id INTEGER;
        UPDATE modelo SET titulo='Rosa',tema_id=1,nivel_id=1;
        CREATE TABLE tema(id INTEGER PRIMARY KEY,nome TEXT);
        INSERT INTO tema VALUES(1,'Flores');
        CREATE TABLE utilizador_tema(id INTEGER PRIMARY KEY,utilizador_id INTEGER REFERENCES utilizador(id),tema_id INTEGER,UNIQUE(utilizador_id,tema_id));
        CREATE TABLE chat_conversa(id INTEGER PRIMARY KEY,utilizador_id INTEGER,submissao_id INTEGER,data_criacao TEXT);
        CREATE TABLE chat_mensagem(id INTEGER PRIMARY KEY,conversa_id INTEGER,remetente TEXT,mensagem TEXT,data_criacao TEXT);
        CREATE TABLE post(id INTEGER PRIMARY KEY,utilizador_id INTEGER,submissao_id INTEGER,legenda TEXT,upload_id INTEGER,estado_moderacao TEXT,data_criacao TEXT);
        CREATE TABLE comentario(id INTEGER PRIMARY KEY,post_id INTEGER,utilizador_id INTEGER,texto TEXT,estado_moderacao TEXT,data_criacao TEXT);
        CREATE TABLE gosto(id INTEGER PRIMARY KEY,post_id INTEGER,utilizador_id INTEGER,data_criacao TEXT,UNIQUE(post_id,utilizador_id));
        CREATE TABLE seguir(id INTEGER PRIMARY KEY,seguidor_id INTEGER,seguido_id INTEGER,data_criacao TEXT,UNIQUE(seguidor_id,seguido_id));
        CREATE TABLE produto(id INTEGER PRIMARY KEY,utilizador_id INTEGER,comprador_id INTEGER,submissao_id INTEGER,upload_id INTEGER,titulo TEXT,descricao TEXT,preco_final NUMERIC,custo_envio NUMERIC,custo_materiais NUMERIC,estado TEXT,transacao_pagamento_id TEXT,estado_moderacao TEXT,data_criacao TEXT);
        INSERT INTO utilizador_submissao VALUES(1,1,1,'Concluido',73,100,'2026-12-01');
        INSERT INTO post VALUES(1,1,1,'Rosa',3,'ativo','2026-12-01');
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
        $token = Utilizador::findOrFail($id)->createToken('teste')->plainTextToken;
        $this->withToken($token);
    };
    ($this->entrar)(1);
    $this->produto = ['utilizador_id' => 1, 'submissao_id' => 1, 'upload_id' => 6, 'titulo' => 'Rosa', 'descricao' => 'Flor', 'preco_final' => 20, 'custo_envio' => 3, 'custo_materiais' => 2];
    $this->anunciar = fn () => $this->postJson('/api/produtos', $this->produto)->assertCreated();
});

it('consulta catálogo, perfil, progresso e detalhes', function () {
    $this->getJson('/api/temas')->assertOk()->assertJsonPath('0.nome', 'Flores');
    $this->getJson('/api/modelos?tema=1&nivel=1')->assertOk()->assertJsonPath('data.0.titulo', 'Rosa');
    $this->getJson('/api/modelos?tema=99')->assertJsonCount(0, 'data');
    $this->getJson('/api/modelos/1')->assertOk()->assertJsonPath('tema.nome', 'Flores');
    $this->getJson('/api/perfil/1')->assertOk()->assertJsonPath('nivel.nome', 'Iniciante');
    $this->getJson('/api/dashboard/1')->assertOk()->assertJsonPath('submissoes_concluidas', 1);
    $this->postJson('/api/submissoes', ['utilizador_id' => 1, 'modelo_id' => 1])->assertCreated();
    $this->postJson('/api/etapas', ['submissao_id' => 2, 'tipo_etapa' => 'Moldada', 'upload_id' => 1])->assertCreated();
    $this->getJson('/api/submissoes')->assertOk()->assertJsonCount(2);
    $this->getJson('/api/submissoes/2')->assertOk()->assertJsonCount(1, 'etapas');
});

it('edita perfil e associa e remove tema', function () {
    $this->putJson('/api/perfil/1', ['nome' => 'Ana'])->assertOk();
    $this->assertDatabaseHas('utilizador', ['id' => 1, 'nome' => 'Ana']);
    $url = '/api/utilizadores/1/temas';
    $this->postJson($url, ['tema_id' => 1])->assertOk();
    $this->assertDatabaseCount('utilizador_tema', 1);
    $this->deleteJson($url, ['tema_id' => 1])->assertOk();
    $this->assertDatabaseCount('utilizador_tema', 0);
});

it('envia mensagem e recupera o histórico', function () {
    $this->postJson('/api/chat/enviar', ['utilizador_id' => 1, 'submissao_id' => 1, 'mensagem' => 'Como pintar?'])->assertOk()->assertJsonStructure(['resposta']);
    $this->getJson('/api/chat/1')->assertOk()->assertJsonCount(2);
});

it('publica, comenta, gosta e segue', function () {
    $this->postJson('/api/posts', ['utilizador_id' => 1, 'submissao_id' => 1, 'legenda' => 'Flor', 'upload_id' => 5])->assertCreated();
    $this->getJson('/api/posts')->assertOk()->assertJsonCount(2);
    ($this->entrar)(2);
    $dados = ['utilizador_id' => 2, 'post_id' => 1];
    $this->postJson('/api/comentarios', $dados + ['texto' => 'Boa!'])->assertCreated();
    $this->getJson('/api/posts/1/comentarios')->assertOk()->assertJsonPath('0.texto', 'Boa!');
    $this->postJson('/api/gostos', $dados)->assertCreated();
    $this->postJson('/api/gostos', $dados)->assertStatus(400);
    $this->getJson('/api/posts/1/gostos')->assertOk()->assertJsonPath('total', 1);
    $par = ['seguidor_id' => 2, 'seguido_id' => 1];
    $this->postJson('/api/seguir', $par)->assertCreated();
    $this->postJson('/api/seguir', $par)->assertStatus(400);
    $this->deleteJson('/api/seguir', $par)->assertOk();
    $this->assertDatabaseCount('seguir', 0);
});

it('cria, consulta, edita e remove anúncio', function () {
    ($this->anunciar)();
    $this->postJson('/api/produtos', $this->produto)->assertStatus(400);
    $this->getJson('/api/produtos')->assertOk()->assertJsonCount(1);
    $this->putJson('/api/produtos/1', ['titulo' => 'Novo'] + $this->produto)->assertOk();
    $this->getJson('/api/produtos/1')->assertOk()->assertJsonPath('titulo', 'Novo');
    $this->deleteJson('/api/produtos/1')->assertOk();
    $this->getJson('/api/produtos/1')->assertNotFound();
});

it('compra uma peça disponível', function () {
    ($this->anunciar)();
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1/comprar')->assertOk();
    $this->assertDatabaseHas('produto', ['comprador_id' => 2, 'estado' => 'Indisponivel']);
});

it('recusa nova compra de peça indisponível', function () {
    ($this->anunciar)();
    DB::table('produto')->update(['estado' => 'Indisponivel']);
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1/comprar')->assertStatus(400);
});

it('rejeita pedidos sem campos obrigatórios', function () {
    foreach (['PUT perfil/1', 'POST utilizadores/1/temas', 'DELETE utilizadores/1/temas', 'POST submissoes', 'POST etapas', 'POST chat/enviar', 'POST posts', 'POST comentarios', 'POST gostos', 'POST seguir', 'DELETE seguir', 'POST produtos', 'PUT produtos/1'] as $pedido) {
        [$verbo,$rota] = explode(' ', $pedido);
        $this->json($verbo, "/api/$rota")->assertStatus(422)->assertJsonStructure(['errors']);
    }
});

it('devolve 404 para recursos inexistentes', function ($rota) {
    $this->getJson('/api/'.$rota)->assertNotFound();
})->with(['perfil/99', 'dashboard/99', 'modelos/99', 'submissoes/99', 'produtos/99', 'chat/99', 'posts/99/gostos', 'posts/99/comentarios']);

it('omite publicações ocultas', function () {
    DB::table('post')->update(['estado_moderacao' => 'oculto']);
    $this->getJson('/api/posts')->assertJsonCount(0);
});

it('protege o histórico de chat sem sessão', function () {
    $this->postJson('/api/chat/enviar', ['utilizador_id' => 1, 'submissao_id' => 1, 'mensagem' => 'Teste'])->assertOk();
    auth()->forgetGuards();
    $this->withoutToken()->getJson('/api/chat/1')->assertUnauthorized();
});

it('valida emails duplicados', function () {
    $this->putJson('/api/perfil/1', ['nome' => 'Ana', 'email' => 'teste2@example.org'])->assertUnprocessable();
});

it('permite manter o email e omite campos privados', function () {
    $this->putJson('/api/perfil/1', ['nome' => 'Ana', 'email' => 'teste1@example.org'])
        ->assertOk()->assertJsonMissingPath('data.email');
    $this->getJson('/api/perfil/1')->assertOk()->assertJsonMissingPath('email');
    $this->getJson('/api/submissoes/1')->assertOk()->assertJsonMissingPath('utilizador.email');
    ($this->anunciar)();
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1/comprar')
        ->assertOk()->assertJsonPath('simulada', true)->assertJsonMissingPath('transacao');
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1/comprar')->assertStatus(400);
    $this->assertDatabaseHas('produto', ['id' => 1, 'comprador_id' => 2]);
    $this->getJson('/api/produtos/1')->assertOk()->assertJsonMissingPath('comprador_id')
        ->assertJsonMissingPath('transacao_pagamento_id');
});

it('respeita a moderação em listagens, detalhes e interações', function ($estado) {
    $dados = ['post_id' => 1, 'utilizador_id' => 1, 'texto' => 'Teste'];
    $this->postJson('/api/comentarios', $dados)->assertCreated();
    DB::table('comentario')->update(['estado_moderacao' => $estado]);
    $this->getJson('/api/posts/1/comentarios')->assertOk()->assertJsonCount(0);
    DB::table('post')->update(['estado_moderacao' => $estado]);
    $this->getJson('/api/posts/1/comentarios')->assertNotFound();
    $this->getJson('/api/posts/1/gostos')->assertNotFound();
    $this->postJson('/api/comentarios', $dados)->assertUnprocessable();
    $this->postJson('/api/gostos', $dados)->assertUnprocessable();
    ($this->anunciar)();
    DB::table('produto')->update(['estado_moderacao' => $estado]);
    $this->getJson('/api/produtos')->assertOk()->assertJsonCount(0);
    $this->getJson('/api/produtos/1')->assertNotFound();
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1/comprar')->assertNotFound();
})->with(['oculto', 'removido']);

it('exige token em todas as rotas privadas', function () {
    auth()->forgetGuards();
    $this->withoutToken();
    foreach (app('router')->getRoutes() as $route) {
        if (in_array('auth:sanctum', $route->middleware(), true)) {
            $this->json($route->methods()[0], '/'.str_replace('{id}', '1', $route->uri()))->assertUnauthorized();
        }
    }
    $this->getJson('/api/modelos')->assertOk();
});

it('valida o token real, identifica o titular e revoga apenas a sessão atual', function () {
    $this->getJson('/api/sessao')->assertOk()->assertJsonPath('id', 1);
    $this->postJson('/api/submissoes', ['modelo_id' => 1])->assertCreated()->assertJsonPath('data.utilizador_id', 1);
    $this->deleteJson('/api/sessao')->assertNoContent();
    auth()->forgetGuards();
    $this->getJson('/api/sessao')->assertUnauthorized();
});

it('recusa tokens expirados e inválidos', function () {
    DB::table('personal_access_tokens')->update(['expires_at' => now()->subMinute()]);
    auth()->forgetGuards();
    $this->getJson('/api/sessao')->assertUnauthorized();
    auth()->forgetGuards();
    $this->withToken('invalido')->getJson('/api/sessao')->assertUnauthorized();
});

it('recusa contas suspensas', function ($estado) {
    DB::table('utilizador')->where('id', 1)->update(['estado_conta' => $estado]);
    auth()->forgetGuards();
    $this->getJson('/api/sessao')->assertForbidden();
})->with(['banido', 'inativo']);

it('isola contas, conversas e peças', function () {
    $this->postJson('/api/chat/enviar', ['submissao_id' => 1, 'mensagem' => 'Teste'])->assertOk();
    ($this->entrar)(2);
    foreach (['chat/1', 'perfil/1', 'dashboard/1', 'submissoes/1'] as $url) {
        $this->getJson('/api/'.$url)->assertNotFound();
    }
    $this->getJson('/api/submissoes')->assertJsonCount(0);
    $this->putJson('/api/perfil/1', ['nome' => 'Outra', 'email' => 'outra@example.org'])->assertNotFound();
    $this->postJson('/api/utilizadores/1/temas', ['tema_id' => 1])->assertNotFound();
    $this->postJson('/api/submissoes', ['utilizador_id' => 1, 'modelo_id' => 1])->assertUnprocessable();
    $this->postJson('/api/etapas', ['submissao_id' => 1])->assertNotFound();
    $this->postJson('/api/chat/enviar', ['submissao_id' => 1])->assertNotFound();
    $this->postJson('/api/posts', ['submissao_id' => 1])->assertNotFound();
});

it('reserva a remoção de anúncios ao vendedor ou administrador', function () {
    ($this->anunciar)();
    $this->putJson('/api/produtos/1/comprar')->assertStatus(400);
    ($this->entrar)(2);
    $this->putJson('/api/produtos/1', $this->produto)->assertNotFound();
    $this->deleteJson('/api/produtos/1')->assertForbidden();
    DB::table('utilizador')->where('id', 2)->update(['perfil' => 'administrador']);
    ($this->entrar)(2);
    $this->deleteJson('/api/produtos/1')->assertOk();
    $this->getJson('/api/perfil/1')->assertNotFound();
});

function imagemCeramica()
{
    return UploadedFile::fake()->createWithContent('foto.png', base64_decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='
    ));
}

it('guarda e associa fotografias privadas ou publicadas', function () {
    config(['uploads.driver' => 'local']);
    Storage::fake('local');
    foreach (['perfil', 'etapa', 'produto', 'publicacao'] as $tipo) {
        $id = $this->postJson('/api/uploads', ['tipo_upload' => $tipo, 'imagem' => imagemCeramica()])
            ->assertCreated()->assertJsonMissingPath('data.caminho')->json('data.id');
        $ids[$tipo] = $id;
        $res = $this->getJson("/api/uploads/$id")->assertOk()->assertHeader('Content-Type', 'image/png');
        expect($res->getContent())->toBe(imagemCeramica()->get());
        $this->getJson("/api/imagens/$id")->assertNotFound();
    }
    $this->putJson('/api/perfil/1', ['nome' => 'Ana', 'upload_id' => $ids['perfil']])->assertOk();
    $this->assertDatabaseHas('utilizador', ['id' => 1, 'upload_id' => $ids['perfil']]);
    $this->postJson('/api/submissoes', ['modelo_id' => 1])->assertCreated();
    $this->postJson('/api/etapas', ['submissao_id' => 2, 'tipo_etapa' => 'Moldada', 'upload_id' => $ids['etapa']])->assertCreated();
    $this->postJson('/api/posts', ['legenda' => 'Teste', 'upload_id' => $ids['perfil']])->assertUnprocessable();
    $this->postJson('/api/posts', ['legenda' => 'Teste', 'upload_id' => $ids['publicacao']])->assertCreated();
    $this->postJson('/api/produtos', ['upload_id' => $ids['produto']] + $this->produto)->assertCreated();
    ($this->entrar)(2);
    $this->getJson('/api/uploads/'.$ids['perfil'])->assertNotFound();
    $this->postJson('/api/posts', ['legenda' => 'Teste', 'upload_id' => $ids['publicacao']])->assertUnprocessable();
    auth()->forgetGuards();
    $this->withoutToken();
    foreach (['publicacao', 'produto'] as $tipo) {
        $this->getJson('/api/imagens/'.$ids[$tipo])->assertOk();
    }
    DB::table('post')->update(['estado_moderacao' => 'oculto']);
    $this->getJson('/api/imagens/'.$ids['publicacao'])->assertNotFound();
});

it('recusa ficheiros falsos, excessivos ou com destino desconhecido', function () {
    config(['uploads.driver' => 'local']);
    Storage::fake('local');
    foreach ([UploadedFile::fake()->createWithContent('falso.png', 'texto'), imagemCeramica()->size(2049)] as $file) {
        $this->postJson('/api/uploads', ['tipo_upload' => 'perfil', 'imagem' => $file])->assertUnprocessable();
    }
    $this->postJson('/api/uploads', ['tipo_upload' => 'outro', 'imagem' => imagemCeramica()])->assertUnprocessable();
    $this->assertDatabaseCount('upload', 6);
});

it('simula escrita e leitura do Blob sem chamadas externas', function () {
    config(['uploads.driver' => 'azure', 'uploads.account' => 'testelocal', 'uploads.container' => 'imagens', 'uploads.sas' => 'sig=fake']);
    Http::preventStrayRequests();
    Http::fakeSequence()->push('', 201)->push(imagemCeramica()->get(), 200)->push('', 403);
    $dados = ['tipo_upload' => 'perfil', 'imagem' => imagemCeramica()];
    $id = $this->postJson('/api/uploads', $dados)->assertCreated()->json('data.id');
    $this->getJson('/api/uploads/'.$id)->assertOk();
    $this->postJson('/api/uploads', $dados)->assertStatus(503);
    $this->assertDatabaseCount('upload', 7);
    Http::assertSent(fn ($r) => $r->method() === 'PUT' && $r->body() === imagemCeramica()->get() && $r->hasHeader('x-ms-blob-type','BlockBlob'));
});

it('inclui temas sem modelos e valida filtros', function () {
    DB::table('tema')->insert(['id' => 2, 'nome' => 'Vasos']);
    $this->getJson('/api/estatisticas/modelos-por-tema')->assertOk()
        ->assertJsonCount(2)->assertJsonPath('0.total_modelos', 1)->assertJsonPath('1.total_modelos', 0);
    $this->getJson('/api/modelos?tema=abc')->assertUnprocessable();
    $this->getJson('/api/modelos?nivel=0')->assertUnprocessable();
});

it('mostra o catálogo completo e só atribuições do titular', function () {
    DB::table('utilizador_medalha')->insert([
        ['utilizador_id'=>1, 'medalha_id'=>1, 'data_atribuicao'=>'2026-01-02 12:00:00'],
        ['utilizador_id'=>2, 'medalha_id'=>2, 'data_atribuicao'=>'2026-01-03 12:00:00'],
    ]);
    $this->getJson('/api/medalhas')->assertOk()->assertJsonCount(4,'data')
        ->assertJsonPath('data.0.desbloqueada',true)
        ->assertJsonPath('data.0.data_atribuicao', fn ($v) => is_string($v))
        ->assertJsonPath('data.1.desbloqueada',false)
        ->assertJsonPath('data.1.data_atribuicao',null)
        ->assertJsonPath('data.3.score_necessario',3000);
    ($this->entrar)(2);
    $this->getJson('/api/medalhas')->assertJsonPath('data.0.desbloqueada',false)->assertJsonPath('data.1.desbloqueada',true);
});

it('devolve só os temas escolhidos pelo titular sem dados da relação', function () {
    $this->postJson('/api/utilizadores/1/temas',['tema_id'=>1])->assertOk();
    $this->getJson('/api/perfil/1')->assertJsonPath('temas.0.nome','Flores')->assertJsonMissingPath('temas.0.pivot');
    ($this->entrar)(2);
    $this->getJson('/api/perfil/2')->assertJsonCount(0,'temas');
});

it('preserva email, perfil e pontuação ao editar o nome', function () {
    $this->putJson('/api/perfil/1',['nome'=>'Brenda','email'=>'outro@example.org'])->assertUnprocessable();
    $antes=DB::table('utilizador')->find(1);
    $this->putJson('/api/perfil/1',['nome'=>'Brenda','perfil'=>'administrador','pontuacao_total'=>9000])->assertOk();
    $this->assertDatabaseHas('utilizador',['id'=>1,'nome'=>'Brenda','email'=>'teste1@example.org','perfil'=>'artista','pontuacao_total'=>$antes->pontuacao_total]);
});

it('permite editar apenas a fotografia e recusa imagens de outro titular', function () {
    $this->putJson('/api/perfil/1',['upload_id'=>4])->assertOk();
    $this->assertDatabaseHas('utilizador',['id'=>1,'nome'=>'Teste','upload_id'=>4]);
    $this->putJson('/api/perfil/1',['upload_id'=>1])->assertUnprocessable();
    ($this->entrar)(2);
    $this->putJson('/api/perfil/2',['upload_id'=>4])->assertUnprocessable();
});

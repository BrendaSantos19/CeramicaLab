<?php

use App\Models\Utilizador;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

uses(TestCase::class);

beforeEach(function () {
    Storage::fake('local');
    app()->bind(\App\Services\AvaliacaoService::class, \Tests\AvaliacaoFixa::class);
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
    config(['app.key'=>'base64:'.base64_encode(random_bytes(32))]);
    $this->produto = ['quantidade'=>1,'email_contacto'=>'loja@example.org','utilizador_id' => 1, 'submissao_id' => 1, 'upload_id' => 6, 'titulo' => 'Rosa', 'descricao' => 'Flor', 'preco_final' => 20, 'custo_envio' => 3, 'custo_materiais' => 2];
    $this->anunciar = function () {
        $this->postJson('/api/produtos', $this->produto)->assertCreated()->assertJsonPath('data.estado_moderacao', 'oculto');
        // Simular aprovação nos cenários que exigem um anúncio público.
        DB::table('produto')->where('submissao_id', 1)->update(['estado_moderacao'=>'ativo']);
    };
});

it('preserva a missão mas bloqueia os percursos acima do nível', function () {
    $id = $this->postJson('/api/submissoes', ['modelo_id'=>1])->assertCreated()->json('conversa_id');
    DB::table('modelo')->update(['nivel_id'=>2]);
    $this->getJson('/api/submissoes')->assertJsonCount(0);
    $this->getJson('/api/submissoes/2')->assertNotFound();
    $this->postJson('/api/submissoes', ['modelo_id'=>1])->assertForbidden();
    $this->postJson('/api/etapas', ['submissao_id'=>2,'tipo_etapa'=>'Moldada','upload_id'=>1])->assertForbidden();
    $this->getJson('/api/chat/'.$id)->assertForbidden();
    $this->postJson('/api/chat/enviar',['submissao_id'=>2,'mensagem'=>'Teste'])->assertForbidden();
    DB::table('utilizador')->where('id',1)->update(['nivel_id'=>2]);
    auth()->forgetGuards();
    $this->getJson('/api/submissoes/2')->assertOk();
    $this->getJson('/api/chat/'.$id)->assertOk();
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
    simularChatAzure();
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
    $this->postJson('/api/gostos', $dados)->assertOk()->assertJsonPath('gostei', true)->assertJsonPath('total', 1);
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
    $this->getJson('/api/produtos/1')->assertNotFound();
    $this->getJson('/api/meus-anuncios')->assertOk()->assertJsonPath('0.titulo', 'Novo')->assertJsonPath('0.estado_moderacao','oculto');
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
    simularChatAzure();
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
    simularChatAzure();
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
    $this->getJson('/api/imagens/'.$ids['produto'])->assertNotFound();
    DB::table('produto')->update(['estado_moderacao'=>'ativo']);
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

function simularChatAzure(int $status = 200): void
{
    Http::preventStrayRequests();
    config(['uploads.ca' => null, 'services.azure_openai' => [
        'enabled' => true, 'endpoint' => 'https://teste.openai.azure.com',
        'key' => 'ficticia', 'deployment' => 'teste', 'timeout' => 5,
        'max_tokens' => 500, 'chat_daily_limit' => 10, 'global_daily_limit' => 20,
        'token_daily_limit' => 100000,
    ]]);
    Http::fake(['https://teste.openai.azure.com/*' => Http::response([
        'choices' => [['message' => ['content' => 'Molda a pétala.']]],
    ], $status)]);
}

it('usa a tentativa atual e apenas as oito mensagens recentes da mesma conversa', function () {
    simularChatAzure();
    DB::table('utilizador_submissao')->insert(['id'=>2,'modelo_id'=>1,'utilizador_id'=>1,'estado_geral'=>'Em Progresso']);
    DB::table('submissao_etapa')->insert(['submissao_id'=>2,'tipo_etapa'=>'Moldada']);
    DB::table('chat_conversa')->insert(['id'=>1,'utilizador_id'=>1,'submissao_id'=>1]);
    foreach (range(1,11) as $i) {
        DB::table('chat_mensagem')->insert(['conversa_id'=>$i===11 ? 2 : 1,
            'remetente'=>$i%2 ? 'utilizador':'IA','mensagem'=>"texto$i",'data_criacao'=>'2026-01-01']);
    }
    $this->postJson('/api/chat/enviar',['submissao_id'=>2,'mensagem'=>'Como pintar?'])
        ->assertOk()->assertExactJson(['resposta'=>'Molda a pétala.']);
    Http::assertSent(function ($request) {
        $m = $request['messages'];
        expect($m)->toHaveCount(10)
            ->and($m[0]['role'])->toBe('system')
            ->and($m[0]['content'])->toContain('Modelo: Rosa','Dificuldade: Iniciante','Peça seca e lixada','1 de 3')
            ->and($m[1])->toBe(['role'=>'user','content'=>'texto3'])
            ->and($m[8])->toBe(['role'=>'assistant','content'=>'texto10'])
            ->and($m[9]['content'])->toBe('Como pintar?');
        return true;
    });
    expect(DB::table('chat_mensagem')->where('conversa_id',1)->orderByDesc('id')->limit(2)->pluck('mensagem')->all())
        ->toBe(['Molda a pétala.','Como pintar?']);
});

it('omite a simulação antiga e reconhece a missão concluída', function () {
    simularChatAzure();
    DB::table('chat_conversa')->insert(['id'=>1,'utilizador_id'=>1,'submissao_id'=>1]);
    foreach (['utilizador'=>'Teste','IA'=>'Esta é uma resposta mock da IA.'] as $autor=>$texto) {
        DB::table('chat_mensagem')->insert(['conversa_id'=>1,'remetente'=>$autor,'mensagem'=>$texto]);
    }
    $this->postJson('/api/chat/enviar',['submissao_id'=>1,'mensagem'=>'Dicas?'])->assertOk();
    Http::assertSent(fn ($r)=>count($r['messages'])===2 && str_contains($r['messages'][0]['content'],'Missão concluída'));
    expect(DB::table('chat_mensagem')->count())->toBe(4);
});

it('evita pedidos e gravações de mensagens quando o chat está bloqueado', function ($ativo,$status) {
    simularChatAzure();
    config(['services.azure_openai.enabled'=>$ativo,'services.azure_openai.chat_daily_limit'=>0]);
    $this->postJson('/api/chat/enviar',['submissao_id'=>1,'mensagem'=>'Teste'])->assertStatus($status);
    Http::assertNothingSent();
    expect(DB::table('chat_mensagem')->count())->toBe(0);
    if (!$ativo) expect(DB::table('chat_conversa')->count())->toBe(0);
})->with([[false,503],[true,429]]);

it('não grava perguntas órfãs se o Azure falhar', function ($erro,$status) {
    simularChatAzure($erro);
    $this->postJson('/api/chat/enviar',['submissao_id'=>1,'mensagem'=>'Teste'])->assertStatus($status);
    Http::assertSentCount(1);
    expect(DB::table('chat_mensagem')->count())->toBe(0);
})->with([[429,429],[500,503]]);
it('recusa a submissão de outra conta antes de contactar a IA', function () {
    simularChatAzure();
    DB::table('utilizador_submissao')->update(['utilizador_id'=>2]);
    $this->postJson('/api/chat/enviar',['submissao_id'=>1,'mensagem'=>'Teste'])->assertNotFound();
    Http::assertNothingSent();
    expect(DB::table('chat_conversa')->count())->toBe(0);
});

it('envia ao chat apenas a ficha escolhida, com materiais e passos ordenados', function ($id, $titulo, $trecho) {
    simularChatAzure();
    $guias = json_decode(file_get_contents(resource_path('dados/guias.json')), true, 512, JSON_THROW_ON_ERROR);
    $guia = $guias[$id];
    expect($guia['titulo'])->toBe($titulo)
        ->and($guia['passos'])->toHaveCount(12)
        ->and(implode(' ', $guia['passos']))->toContain($trecho);

    DB::statement('ALTER TABLE modelo ADD COLUMN descricao TEXT');
    DB::table('modelo')->update(['titulo' => $titulo, 'descricao' => str_repeat('á', 850)]);
    $this->postJson('/api/chat/enviar', ['submissao_id'=>1, 'mensagem'=>'Como começo?'])->assertOk();
    Http::assertSentCount(1);
    Http::assertSent(function ($pedido) use ($guia, $guias, $id) {
        $texto = $pedido['messages'][0]['content'];
        expect(mb_strlen($texto))->toBeLessThanOrEqual(4000)
            ->and($texto)->toContain($guia['materiais']);
        $linhas = [];
        foreach ($guia['passos'] as $i => $passo) {
            $linhas[] = ($i + 1).'. '.$passo;
        }
        expect($texto)->toContain(implode("\n", $linhas));
        foreach ($guias as $chave => $outra) {
            if ($chave !== $id) {
                expect($texto)->not->toContain($outra['materiais']);
            }
        }
        return true;
    });
})->with([
    ['missao_gato', 'Gatinho Sentado', 'marca os dedos'],
    ['missao_rosa', 'Rosa Decorativa', 'bordos das pétalas'],
    ['missao_raposa', 'Raposa Anime', 'cauda volumosa'],
    ['missao_dragao', 'Mini Dragão', 'asas e escamas'],
    ['missao_coruja', 'Coruja Realista', 'penas do peito'],
]);

it('reconhece o dragão sem acento e não inventa uma ficha desconhecida', function () {
    $guias = app(\App\Services\GuiaModeloService::class);
    expect($guias->procurar(' MINI DRAGAO ')['titulo'])->toBe('Mini Dragão')
        ->and($guias->procurar('Modelo inexistente'))->toBeNull()
        ->and($guias->instrucoes('Modelo inexistente'))->toContain('Ficha oficial indisponível');
});

it('valida o acabamento antes de registar uma etapa',function(){
    $this->postJson('/api/submissoes',['modelo_id'=>1])->assertCreated();
    $dados=['submissao_id'=>2,'upload_id'=>1];
    foreach ([['Moldada','natural'],['Finalizada','desconhecido']] as [$tipo,$valor]) {
        $this->postJson('/api/etapas',$dados+['tipo_etapa'=>$tipo,'acabamento'=>$valor])
            ->assertUnprocessable()->assertJsonValidationErrors('acabamento');
    }
    foreach (['Moldada','Seca_Lixada','Finalizada'] as $i=>$tipo) {
        $dados['upload_id']=$i+1;
        if ($i===2) $dados['acabamento']='natural';
        $this->postJson('/api/etapas',$dados+['tipo_etapa'=>$tipo])->assertCreated();
    }
});

it('separa avaliação e confirmação da etapa', function ($estado, $nota, $aceite) {
    app()->instance(\App\Services\AvaliacaoService::class, new \App\Services\AvaliacaoService);
    config(['services.azure_openai.enabled' => false]);
    if ($nota === 75) {
        DB::table('utilizador_submissao')->where('id', 1)->update(['utilizador_id'=>2]);
    }
    $this->postJson('/api/submissoes', ['modelo_id' => 1])->assertCreated();
    $dados = ['submissao_id'=>2, 'tipo_etapa'=>'Moldada', 'upload_id'=>1];
    $this->postJson('/api/etapas', $dados + ['pontos'=>999])->assertStatus(410);
    $this->postJson('/api/etapas/avaliar', $dados)->assertStatus(503);
    config(['services.azure_openai.enabled' => true]);
    $this->mock(\App\Services\ImagemIAService::class)->shouldReceive('preparar')->once()->andReturn(['data_url'=>'foto','tamanho_bytes'=>4]);
    $this->mock(\App\Services\AzureOpenAIService::class)->shouldReceive('avaliarFotografia')->once()->andReturn([
        'avaliacao'=>['estado'=>$estado, 'feedback'=>'Forma', 'melhoria'=>'Alisa a base'],
        'percentagem'=>$nota,
    ]);
    $id = $this->postJson('/api/etapas/avaliar', $dados)->assertOk()->json('avaliacao_id');
    $this->postJson('/api/etapas/avaliar',$dados)->assertOk()->assertJsonPath('avaliacao_id',$id);
    expect(DB::table('submissao_etapa')->count())->toBe(0);
    if (! $aceite) {
        expect($id)->toBeNull();
        return;
    }
    $dados['avaliacao_id'] = $id;
    $this->postJson('/api/etapas', array_replace($dados,['upload_id'=>2]))->assertStatus(410);
    $this->postJson('/api/etapas', $dados)->assertCreated()->assertJsonPath('data.pontos',$nota === 75 ? 20 : 0);
    $this->postJson('/api/etapas', $dados)->assertConflict();
    expect(DB::table('submissao_etapa')->count())->toBe(1);
})->with([
    ['avaliada',75,true], ['avaliada',50,true], ['avaliada',49.99,false], ['nova_fotografia',null,false],
    ['modelo_incorreto',null,false], ['fotografia_adicional',null,false],
]);

it('protege o envio sem registar progresso nem consumir IA real', function ($cenario, $status, $codigo) {
    config(['services.azure_openai.enabled' => true]);
    $this->postJson('/api/submissoes', ['modelo_id' => 1])->assertCreated();
    $dados = ['submissao_id'=>2, 'tipo_etapa'=>'Moldada', 'upload_id'=>2];
    $ia = $this->mock(\App\Services\AzureOpenAIService::class);
    $imagens = $this->mock(\App\Services\ImagemIAService::class);
    $imagens->shouldReceive('preparar')->andReturn(['data_url'=>'foto','tamanho_bytes'=>4]);
    if ($cenario === 'quota') {
        $ia->shouldReceive('avaliarFotografia')->once()->andThrow(new \App\Services\LimiteDiarioIA('Limite',429));
    } else {
        $ia->shouldNotReceive('avaliarFotografia');
    }
    if ($cenario === 'copia') {
        DB::table('upload')->where('id',1)->update(['tamanho_bytes'=>4]);
        DB::table('submissao_etapa')->insert(['submissao_id'=>1,'upload_id'=>1,'tipo_etapa'=>'Moldada']);
    }
    if ($cenario === 'angulo') {
        $dados['upload_adicional_id'] = 3;
    }
    if ($cenario === 'simultaneo') {
        $lock = \Illuminate\Support\Facades\Cache::store('array')->getStore()->lock('etapa:conta:1',30);
        expect($lock->get())->toBeTrue();
    }
    try {
        $this->postJson('/api/etapas/avaliar',$dados)->assertStatus($status)->assertJsonPath('codigo',$codigo);
        expect(DB::table('submissao_etapa')->where('submissao_id',2)->count())->toBe(0);
    } finally {
        if (isset($lock)) $lock->release();
    }
})->with([
    ['copia',422,'foto_repetida'], ['angulo',422,'foto_repetida'],
    ['simultaneo',423,'em_curso'], ['quota',429,'limite_diario'],
]);

it('lista apenas peças próprias concluídas, permitidas e sem anúncio', function () {
    DB::table('utilizador_submissao')->insert([
        ['id'=>2,'utilizador_id'=>2,'modelo_id'=>1,'estado_geral'=>'Concluido'],
        ['id'=>3,'utilizador_id'=>1,'modelo_id'=>1,'estado_geral'=>'Em Progresso'],
    ]);
    $this->getJson('/api/pecas-para-venda')->assertOk()->assertExactJson([['id'=>1,'titulo'=>'Rosa']]);
    ($this->anunciar)();
    DB::table('produto')->update(['estado'=>'Vendido','estado_moderacao'=>'oculto']);
    $this->getJson('/api/pecas-para-venda')->assertOk()->assertExactJson([]);
});

it('permite anúncios sem descrição e conserva o texto numa edição parcial', function () {
    $dados = $this->produto;
    unset($dados['descricao']);
    $this->postJson('/api/produtos', $dados)->assertCreated();
    expect(DB::table('produto')->value('descricao'))->toBe('');
    $this->putJson('/api/produtos/1', $this->produto)->assertOk();
    $this->putJson('/api/produtos/1', $dados)->assertOk();
    expect(DB::table('produto')->value('descricao'))->toBe('Flor');
    $this->putJson('/api/produtos/1', $dados + ['descricao'=>null])->assertOk();
    expect(DB::table('produto')->value('descricao'))->toBe('');
});

it('obtém o modelo da peça sem expor o consumo ou aceitar peças de terceiros ou anunciadas', function () {
    config(['services.azure_openai.enabled'=>true]);
    $ia=$this->mock(\App\Services\AzureOpenAIService::class);
    $ia->shouldReceive('conversar')->once()->withArgs(function($id,$mensagens){
        $dados=json_decode($mensagens[1]['content'],true);
        return $dados['titulo']==='Rosa' && $dados['dificuldade']==='Iniciante';
    })->andReturn(['mensagem'=>'{"preco_sugerido":10,"justificacao":"Boa margem."}']);
    $s=app(\App\Services\SugestaoPrecoService::class);
    $conta=Utilizador::findOrFail(1);
    expect($s->sugerirParaPeca($conta,1,5,2))->not->toHaveKey('tokens_total');
    DB::table('utilizador_submissao')->insert([
        ['id'=>2,'utilizador_id'=>2,'modelo_id'=>1,'estado_geral'=>'Concluido'],
        ['id'=>3,'utilizador_id'=>1,'modelo_id'=>1,'estado_geral'=>'Em Progresso'],
    ]);
    ($this->anunciar)();
    foreach([1,2,3] as $id){
        expect(fn()=>$s->sugerirParaPeca($conta,$id,5,2))->toThrow(\Illuminate\Database\Eloquent\ModelNotFoundException::class);
    }
});

it('mantém a sugestão desativada e valida antes de chamar a IA', function () {
    config(['services.azure_openai.enabled' => false]);
    $this->mock(\App\Services\AzureOpenAIService::class)->shouldNotReceive('conversar');
    $rota = '/api/produtos/sugerir-preco';
    $dados = ['submissao_id'=>1,'custo_materiais'=>5,'custo_envio'=>0];
    $this->postJson($rota, $dados)->assertStatus(503)->assertJsonPath('codigo','ia_desativada');
    $this->postJson($rota, [])->assertUnprocessable()->assertJsonValidationErrors(array_keys($dados));
    $this->postJson($rota, ['custo_materiais'=>-1,'custo_envio'=>'0.001']+$dados)
        ->assertUnprocessable()->assertJsonValidationErrors(['custo_materiais','custo_envio']);
});

it('sugere o preço da peça da conta autenticada sem criar anúncio e limita repetições', function () {
    config(['services.azure_openai.enabled' => true]);
    $this->mock(\App\Services\AzureOpenAIService::class)->shouldReceive('conversar')->once()
        ->andReturn(['mensagem'=>'{"preco_sugerido":18,"justificacao":"Margem."}','tokens_total'=>60]);
    $rota = '/api/produtos/sugerir-preco';
    $dados = ['submissao_id'=>1,'custo_materiais'=>'5.20','custo_envio'=>'3.50'];
    $this->postJson($rota, ['submissao_id'=>999]+$dados)->assertNotFound();
    for ($i=0; $i<4; $i++) {
        $this->postJson($rota,$dados)->assertOk()->assertExactJson(['data'=>[
            'custo_total'=>8.7,'preco_sugerido'=>18,'justificacao'=>'Margem.',
        ]]);
    }
    $this->postJson($rota,$dados)->assertStatus(429);
    expect(DB::table('produto')->count())->toBe(0);
});

it('não expõe erros internos da sugestão de preço', function ($status, $codigo) {
    config(['services.azure_openai.enabled' => true]);
    $erro = $codigo === 'limite_diario'
        ? new \App\Services\LimiteDiarioIA('privado',429)
        : new RuntimeException('privado',$status === 503 ? 401 : $status);
    $this->mock(\App\Services\AzureOpenAIService::class)->shouldReceive('conversar')->once()->andThrow($erro);
    $this->postJson('/api/produtos/sugerir-preco',['submissao_id'=>1,'custo_materiais'=>5,'custo_envio'=>0])
        ->assertStatus($status)->assertJsonPath('codigo',$codigo)->assertDontSee('privado');
})->with([[429,'limite_diario'],[429,'sugestao_indisponivel'],[423,'sugestao_indisponivel'],[503,'sugestao_indisponivel']]);

it('reserva a peça para revisão e impede publicação direta e duplicação', function () {
    $dados = ['estado_moderacao'=>'ativo', 'preco_final'=>'1.20'] + $this->produto;
    unset($dados['utilizador_id'], $dados['descricao']);
    $this->postJson('/api/produtos', $dados)->assertCreated()->assertJsonPath('data.estado_moderacao', 'oculto');
    $this->getJson('/api/produtos')->assertJsonCount(0);
    $this->getJson('/api/produtos/1')->assertNotFound();
    $this->getJson('/api/pecas-para-venda')->assertExactJson([]);
    $this->postJson('/api/produtos', $dados)->assertStatus(400);
    $this->assertDatabaseCount('produto', 1);
});

it('recusa custos inválidos e peças em curso', function () {
    $this->postJson('/api/produtos', ['custo_envio'=>'0.001'] + $this->produto)->assertUnprocessable();
    DB::table('utilizador_submissao')->update(['estado_geral'=>'Em Progresso']);
    $this->postJson('/api/produtos', $this->produto)->assertStatus(400);
    $this->assertDatabaseCount('produto', 0);
});

it('separa anúncios por conta e exige sessão', function () {
    ($this->anunciar)();
    $this->getJson('/api/meus-anuncios')->assertOk()->assertJsonCount(1)->assertJsonMissingPath('0.comprador_id');
    ($this->entrar)(2);
    $this->getJson('/api/meus-anuncios')->assertExactJson([]);
    auth()->forgetGuards();
    $this->withoutToken()->getJson('/api/meus-anuncios')->assertUnauthorized();
});

it('preserva anúncios indisponíveis e removidos', function ($estado,$moderacao) {
    ($this->anunciar)();
    DB::table('produto')->update(['estado'=>$estado,'estado_moderacao'=>$moderacao]);
    $this->putJson('/api/produtos/1',$this->produto)->assertStatus(409);
    $this->deleteJson('/api/produtos/1')->assertStatus(409);
    $this->assertDatabaseCount('produto',1);
})->with([['Indisponivel','ativo'],['Disponivel','removido']]);
it('reserva o WhatsApp ao comprador autenticado de uma peça ativa', function () {
    config(['app.key'=>'base64:'.base64_encode(random_bytes(32))]);
    $this->produto['whatsapp'] = '+351900000000';
    $this->postJson('/api/produtos',$this->produto)->assertCreated();
    $this->getJson('/api/meus-anuncios')->assertOk()->assertJsonPath('0.whatsapp',$this->produto['whatsapp']);
    expect(Storage::disk('local')->get('contactos/1/1.enc'))->not->toContain('+351900000000');
    ($this->entrar)(2);
    $this->getJson('/api/produtos/1/contacto')->assertNotFound();
    DB::table('produto')->update(['estado_moderacao'=>'ativo']);
    $this->getJson('/api/produtos')->assertJsonPath('0.vendedor.nome','Teste')->assertJsonMissingPath('0.whatsapp')->assertJsonMissingPath('0.custo_materiais');
    $this->getJson('/api/produtos/1/contacto')->assertOk()->assertJsonPath('whatsapp','+351900000000');
    ($this->entrar)(1);
    $this->getJson('/api/produtos/1/contacto')->assertForbidden();
    $this->produto = array_diff_key($this->produto, ['whatsapp'=>true]);
    $this->putJson('/api/produtos/1',['whatsapp'=>null]+$this->produto)->assertOk();
    Storage::disk('local')->assertExists('contactos/1/1.enc');
    $this->getJson('/api/meus-anuncios')->assertJsonPath('0.whatsapp',null)->assertJsonPath('0.email_contacto','loja@example.org');
    auth()->forgetGuards();
    $this->withoutToken()->getJson('/api/produtos/1/contacto')->assertUnauthorized();
});

it('recusa contactos fora do formato internacional',function(){
    $this->postJson('/api/produtos',['whatsapp'=>'https://example.com']+$this->produto)->assertUnprocessable();
});
it('controla vendas parciais, concorrentes e esgotamento',function(){
    $this->produto['quantidade']=3;
    ($this->anunciar)();
    $rota='/api/produtos/1/vendas';
    ($this->entrar)(2);
    $this->postJson($rota,['quantidade'=>1,'anterior'=>3])->assertNotFound();
    $this->getJson('/api/produtos/1/contacto')->assertJsonPath('email_contacto','loja@example.org');
    ($this->entrar)(1);
    $this->postJson($rota,['quantidade'=>4,'anterior'=>3])->assertStatus(422);
    $this->postJson($rota,['quantidade'=>2,'anterior'=>3])->assertJsonPath('quantidade',1);
    $this->postJson($rota,['quantidade'=>1,'anterior'=>3])->assertStatus(409);
    $this->getJson('/api/produtos')->assertJsonPath('0.quantidade',1)->assertJsonMissingPath('0.email_contacto');
    $this->postJson($rota,['quantidade'=>1,'anterior'=>1])->assertJsonPath('vendidas',3);
    $this->getJson('/api/produtos')->assertJsonCount(0);
    $this->getJson('/api/meus-anuncios')->assertJsonPath('0.quantidade',0);
    $this->getJson('/api/pecas-para-venda')->assertJsonPath('0.id',1);
    $this->postJson('/api/produtos',$this->produto)->assertCreated()->assertJsonPath('data.estado_moderacao','oculto');
    $this->getJson('/api/pecas-para-venda')->assertExactJson([]);
    $this->getJson('/api/meus-anuncios')->assertJsonCount(2)->assertJsonPath('1.vendidas',3);
});

it('exige contacto e valida quantidade',function(){
    foreach ([['email_contacto'=>null],['whatsapp'=>'+35176539'],['email_contacto'=>'invalido'],['quantidade'=>0]] as $erro) {
        $this->postJson('/api/produtos',$erro+$this->produto)->assertUnprocessable();
    }
});
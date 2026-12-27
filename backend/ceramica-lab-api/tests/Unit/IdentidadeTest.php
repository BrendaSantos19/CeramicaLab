<?php

use Firebase\JWT\JWT;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Auth\AuthManager;
use Tests\TestCase;
use App\Services\Identidade;

uses(TestCase::class);

$gerarDados = null;

beforeEach(function () use (&$gerarDados) {
    $tenant = '12345678-1234-4234-8234-123456789012';
    config(['database.default'=>'isolado','database.connections'=>[
        'isolado'=>['driver'=>'sqlite','database'=>':memory:','prefix'=>'']],
        'identidade.google'=>'google-id','identidade.microsoft'=>'ms-id','identidade.tenant'=>$tenant]);
    DB::unprepared("CREATE TABLE utilizador(id INTEGER PRIMARY KEY, nome TEXT, email TEXT UNIQUE, perfil TEXT, estado_conta TEXT, nivel_id INTEGER, pontuacao_total INTEGER, data_registo TEXT, ultimo_login TEXT);
        CREATE TABLE nivel(id INTEGER PRIMARY KEY, ordem INTEGER);
        INSERT INTO nivel VALUES(1,1);");
    foreach (['2026_12_18_150000_create_identidades_table','2026_12_02_210227_create_personal_access_tokens_table'] as $m) {
        (require database_path("migrations/$m.php"))->up();
    }
    $options = ['private_key_bits'=>2048, 'private_key_type'=>OPENSSL_KEYTYPE_RSA];
    if (PHP_OS_FAMILY === 'Windows') {
        $options['config'] = dirname(PHP_BINARY).'/ext/openssl/tests/openssl.cnf';
    }
    $key = openssl_pkey_new($options);
    $rsa = openssl_pkey_get_details($key)['rsa'];
    
    // Impedir pedidos reais durante os testes
    Http::preventStrayRequests();

    // Criar uma chave pública de teste
    $chavePublica = [
        'kty' => 'RSA',
        'kid' => 'teste',
        'alg' => 'RS256',
        'use' => 'sig',
        'n' => JWT::urlsafeB64Encode($rsa['n']),
        'e' => JWT::urlsafeB64Encode($rsa['e']),
    ];

    // Simular as respostas dos fornecedores externos
    Http::fake([

        // Google
        'https://www.googleapis.com/oauth2/v3/certs' =>
            Http::response([
                'keys' => [$chavePublica],
            ], 200),

        // Microsoft
        'https://login.microsoftonline.com/common/discovery/v2.0/keys' =>
            Http::response([
                'keys' => [
                    array_merge($chavePublica, [
                        'issuer' => 'https://login.microsoftonline.com/{tenantid}/v2.0',
                    ]),
                ],
            ], 200),
    ]);
    $gerarDados = function (
    $p,
    $extra = [],
    $incluirNonce = true
    ) use ($tenant, $key) {

        // Dados comuns aos tokens Google e Microsoft
        $claims = $extra + [
            'sub' => '123',
            'iat' => time(),
            'exp' => time() + 300,
            'tid' => $tenant,
            'jti' => bin2hex(random_bytes(6)),
            'email' => 'ana@example.org',
            'email_verified' => true,
            'name' => 'Ana',

            'aud' => $p === 'google'
                ? 'google-id'
                : 'ms-id',

            'iss' => $p === 'google'
                ? 'https://accounts.google.com'
                : "https://login.microsoftonline.com/$tenant/v2.0",
        ];

        // Gerar um Nonce apenas para a Google
        if (
            $p === 'google'
            && $incluirNonce
            && !array_key_exists('nonce', $claims)
        ) {
            $claims['nonce'] = app(Identidade::class)->gerarNonce();
        }

        // Criar o token de identidade simulado
        return [
            'provedor' => $p,

            'id_token' => JWT::encode(
                $claims,
                $key,
                'RS256',
                'teste'
            ),
        ];
    };
});

it('emite, valida e revoga a sessão e impede reutilização',
    function ($p) use (&$gerarDados) {
    $dados=$gerarDados($p);
    $token=$this->postJson('/api/sessao',$dados)->assertOk()->json('token');
    $this->postJson('/api/sessao',$dados)->assertUnauthorized();
    app(AuthManager::class)->forgetGuards();
    $this->withToken($token)->getJson('/api/sessao')->assertOk()->assertJsonPath('perfil','artista');
    app(AuthManager::class)->forgetGuards();
    $this->deleteJson('/api/sessao')->assertNoContent();
    app(AuthManager::class)->forgetGuards();
    $this->getJson('/api/sessao')->assertUnauthorized();
    $this->withoutToken()->postJson('/api/sessao',$gerarDados($p))->assertOk();
    $this->assertDatabaseCount('utilizador',1);
    DB::table('utilizador')->update(['estado_conta'=>'bloqueado']);
    $this->postJson('/api/sessao',$gerarDados($p))->assertForbidden();
})->with(['google','microsoft']);

it('recusa tokens inválidos e associação automática por email',
    function () use (&$gerarDados) {
    foreach ([['aud'=>'outro'],['exp'=>time()-1],['iss'=>'outro'],['email_verified'=>false]] as $erro) {
        $this->postJson('/api/sessao',$gerarDados('google',$erro))->assertUnauthorized();
    }
    $d=$gerarDados('google');
    $d['id_token'].='abc';
    $this->postJson('/api/sessao',$d)->assertUnauthorized();
    $this->postJson('/api/sessao',$gerarDados('microsoft',['tid'=>'outro']))->assertUnauthorized();
    $this->assertDatabaseCount('personal_access_tokens',0);
    $this->postJson('/api/sessao',$gerarDados('google'))->assertOk();
    $this->postJson('/api/sessao',$gerarDados('microsoft'))->assertConflict();
});

it('permite autenticação Microsoft de outro diretório',
    function () use (&$gerarDados) {
    // Simular um diretório diferente
    $outroTenant = '87654321-4321-4321-8321-210987654321';

    // Criar os dados de autenticação
    $dados = $gerarDados('microsoft', [
        'tid' => $outroTenant,
        'iss' => "https://login.microsoftonline.com/{$outroTenant}/v2.0",
        'email' => 'artista@example.org',
    ]);

    // Tentar iniciar sessão
    $this->postJson('/api/sessao', $dados)
        ->assertOk()
        ->assertJsonStructure([
            'nome',
            'token',
        ]);

    // Confirmar a criação do utilizador
    $this->assertDatabaseCount('utilizador', 1);

    // Confirmar a criação da identidade externa
    $this->assertDatabaseCount('identidades', 1);
});

it('rejeita Microsoft quando o diretório e o emissor não coincidem',
    function () use (&$gerarDados) {

        $dados = $gerarDados('microsoft', [
            'tid' => '87654321-4321-4321-8321-210987654321',

            'iss' => 'https://login.microsoftonline.com/12345678-1234-4234-8234-123456789012/v2.0',
        ]);

        // O acesso deve ser rejeitado
        $this->postJson('/api/sessao', $dados)
            ->assertUnauthorized();

        // Nenhum utilizador deve ser criado
        $this->assertDatabaseCount('utilizador', 0);

        // Nenhuma sessão deve ser criada
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }
);

it('gera um nonce válido para autenticação Google', function () {

    $resposta = $this->postJson('/api/sessao/nonce');

    $resposta
        ->assertOk()
        ->assertJsonStructure([
            'nonce',
            'expires_in',
        ])
        ->assertJsonPath('expires_in', 300);

    $nonce = $resposta->json('nonce');

    $this->assertIsString($nonce);

    $this->assertSame(64, strlen($nonce));

    $this->assertMatchesRegularExpression(
        '/\A[a-f0-9]{64}\z/',
        $nonce
    );
});

it('gera nonces diferentes em pedidos consecutivos', function () {

    $nonce1 = $this->postJson('/api/sessao/nonce')
        ->assertOk()
        ->json('nonce');

    $nonce2 = $this->postJson('/api/sessao/nonce')
        ->assertOk()
        ->json('nonce');

    $this->assertNotSame($nonce1, $nonce2);
});

it('rejeita autenticação Google sem nonce',
    function () use (&$gerarDados) {

        // Criar um token sem Nonce
        $dados = $gerarDados('google', [], false);

        // Tentar iniciar sessão
        $this->postJson('/api/sessao', $dados)
            ->assertUnauthorized();

        // Confirmar que não foram criados registos
        $this->assertDatabaseCount('utilizador', 0);

        $this->assertDatabaseCount('identidades', 0);

        $this->assertDatabaseCount(
            'personal_access_tokens',
            0
        );
    }
);

it('rejeita um nonce não emitido pelo Laravel',
    function () use (&$gerarDados) {

        // Gerar um valor que não foi guardado na cache
        $nonceInexistente = bin2hex(random_bytes(32));

        $dados = $gerarDados('google', [
            'nonce' => $nonceInexistente,
        ]);

        $this->postJson('/api/sessao', $dados)
            ->assertUnauthorized();

        $this->assertDatabaseCount('utilizador', 0);

        $this->assertDatabaseCount(
            'personal_access_tokens',
            0
        );
    }
);

it('impede a reutilização do mesmo nonce em tokens diferentes',
    function () use (&$gerarDados) {

        // Solicitar um Nonce ao Laravel
        $nonce = $this->postJson('/api/sessao/nonce')
            ->assertOk()
            ->json('nonce');

        // Criar o primeiro token
        $primeiroToken = $gerarDados('google', [
            'nonce' => $nonce,
        ]);

        // Criar outro token com o mesmo Nonce
        $segundoToken = $gerarDados('google', [
            'nonce' => $nonce,
        ]);

        // Confirmar que os tokens são diferentes
        $this->assertNotSame(
            $primeiroToken['id_token'],
            $segundoToken['id_token']
        );

        // Primeira autenticação autorizada
        $this->postJson('/api/sessao', $primeiroToken)
            ->assertOk();

        // Segunda autenticação rejeitada
        $this->postJson('/api/sessao', $segundoToken)
            ->assertUnauthorized();

        // Apenas um utilizador e uma sessão
        $this->assertDatabaseCount('utilizador', 1);

        $this->assertDatabaseCount('identidades', 1);

        $this->assertDatabaseCount(
            'personal_access_tokens',
            1
        );
    }
);

it('rejeita um nonce após cinco minutos',
    function () use (&$gerarDados) {

        // Gerar o Nonce
        $nonce = $this->postJson('/api/sessao/nonce')
            ->assertOk()
            ->json('nonce');

        // Avançar o relógio do Laravel em 301 segundos
        $this->travel(301)->seconds();

        try {

            // Criar um novo token com o Nonce expirado
            $dados = $gerarDados('google', [
                'nonce' => $nonce,
            ]);

            $this->postJson('/api/sessao', $dados)
                ->assertUnauthorized();

            $this->assertDatabaseCount('utilizador', 0);

            $this->assertDatabaseCount(
                'personal_access_tokens',
                0
            );

        } finally {

            // Restaurar o relógio da aplicação
            $this->travelBack();
        }
    }
);
it('tolera apenas pequena diferença de emissão Google e restaura a margem', function () use (&$gerarDados) {
    $antes = JWT::$leeway;
    $dados = $gerarDados('google', ['iat' => time() + 5]);
    $this->postJson('/api/sessao', $dados)->assertOk();
    expect(JWT::$leeway)->toBe($antes);
    $this->postJson('/api/sessao', $dados)->assertUnauthorized();
});

it('mantém os limites temporais e recusa sessão inválida', function () use (&$gerarDados) {
    $antes = JWT::$leeway;
    foreach ([
        ['google', ['iat' => time() + 30]],
        ['google', ['iat' => time() + 30, 'nbf' => time() - 1]],
        ['google', ['iat' => time() - 30, 'exp' => time() - 1]],
        ['google', ['nbf' => time() + 9]],
        ['google', ['iat' => time() - 601]],
        ['microsoft', ['iat' => time() + 9]],
    ] as [$provedor, $claims]) {
        $this->postJson('/api/sessao', $gerarDados($provedor, $claims))->assertUnauthorized();
        expect(JWT::$leeway)->toBe($antes);
    }
    $this->assertDatabaseCount('personal_access_tokens', 0);
});

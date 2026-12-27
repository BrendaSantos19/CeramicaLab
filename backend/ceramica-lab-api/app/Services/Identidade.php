<?php

namespace App\Services;

use App\Models\Utilizador;
use Firebase\JWT\JWK;
use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class Identidade
{
    // Gerar um desafio de autenticação para a Google
    public function gerarNonce(): string
    {
        // Gerar 32 bytes aleatórios
        $nonce = bin2hex(random_bytes(32));

        // Utilizar memória nos testes e ficheiros em desenvolvimento
        $cache = Cache::store(
            app()->runningUnitTests() ? 'array' : 'file'
        );

        // Criar uma chave para identificar o desafio
        $chave = 'google_nonce:' . hash('sha256', $nonce);

        // Guardar o desafio durante 5 minutos
        $guardado = $cache->put($chave, true, 300);

        abort_unless($guardado, 503);

        return $nonce;
    }

    // Validar e consumir um desafio Google
    private function consumirNonce(mixed $nonce): void
    {
        // Confirmar o formato do Nonce
        abort_unless(
            is_string($nonce)
            && preg_match('/\A[a-f0-9]{64}\z/', $nonce) === 1,
            401,
            'Nonce inválido.'
        );

        $cache = Cache::store(
            app()->runningUnitTests() ? 'array' : 'file'
        );

        $chave = 'google_nonce:' . hash('sha256', $nonce);

        // Confirmar que o desafio existe e ainda não expirou
        abort_unless(
            $cache->get($chave) === true,
            401,
            'Nonce inexistente ou expirado.'
        );

        // Impedir que dois pedidos consumam o mesmo desafio
        $primeiraUtilizacao = $cache->add(
            $chave . ':utilizado',
            true,
            300
        );

        abort_unless(
            $primeiraUtilizacao,
            401,
            'Nonce já utilizado.'
        );

        // Remover o desafio original
        $cache->forget($chave);
    }

    public function entrar(string $provedor, string $token): array
    {
        // Identificar o fornecedor de autenticação
        $google = $provedor === 'google';

        abort_unless(
            in_array($provedor, ['google', 'microsoft'], true),
            422
        );

        // Obter o identificador da aplicação
        $cliente = config("identidade.$provedor");

        abort_unless($cliente, 503);

        // Endereço das chaves públicas do fornecedor
        $url = $google
            ? 'https://www.googleapis.com/oauth2/v3/certs'
            : 'https://login.microsoftonline.com/common/discovery/v2.0/keys';

        $cache = Cache::store(app()->runningUnitTests() ? 'array' : 'file');
        try {
            $jwks = $cache->remember('jwks:'.sha1($url), 900,
                fn () => Http::withOptions(PHP_OS_FAMILY === 'Windows'
                    ? ['curl' => [CURLOPT_SSL_OPTIONS => CURLSSLOPT_NATIVE_CA]] : [])->timeout(8)->get($url)->throw()->json());
            $keys = array_filter($jwks['keys'], fn ($k) => $k['kty'] === 'RSA'
                && ($k['use'] ?? 'sig') === 'sig' && ($k['alg'] ?? 'RS256') === 'RS256');
            // Obter os cabeçalhos e validar a assinatura do token
            $headers = new \stdClass();

            $chaves = JWK::parseKeySet(['keys' => $keys], 'RS256');
            $margem = $google ? 10 : 0;
            $anterior = JWT::$leeway;
            try {
                JWT::$leeway = $margem;
                $claims = JWT::decode($token, $chaves, $headers);
            } finally {
                JWT::$leeway = $anterior;
            }
        } catch (\Illuminate\Http\Client\HttpClientException $e) {
            abort(503);
        } catch (\Throwable $e) {

            logger()->warning('Erro na validação do JWT', [
                'provedor' => $provedor,
                'tipo_erro' => get_class($e),
            ]);

            abort(401);
        }
      
        // Manter a expiração e o limite de idade estritos, mesmo com margem no iat.
        $agora = time();
        abort_unless(
            ($claims->aud ?? null) === $cliente
            && is_int($claims->exp ?? null)
            && is_int($claims->iat ?? null)
            && $claims->exp > $agora
            && $claims->iat <= $agora + $margem
            && $claims->iat >= $agora - 600
            && $claims->exp > $claims->iat
            && (!isset($claims->nbf) || (is_int($claims->nbf) && $claims->nbf <= $agora))
            && is_string($claims->sub ?? null)
            && $claims->sub !== '',
            401
        );

        // Validação específica da Google
        if ($google) {

            $emissores = [
                'accounts.google.com',
                'https://accounts.google.com',
            ];

            abort_unless(
                in_array($claims->iss ?? null, $emissores, true)
                && ($claims->email_verified ?? false) === true,
                401
            );

            // Confirmar que o Nonce foi emitido pelo Laravel
            $this->consumirNonce($claims->nonce ?? null);
            
            $emissor = 'accounts.google.com';

        } else {

            // Validação específica da Microsoft
            $tenant = $claims->tid ?? null;

            abort_unless(
                is_string($tenant) && Str::isUuid($tenant),
                401
            );

            $emissor = "https://login.microsoftonline.com/{$tenant}/v2.0";

            abort_unless(
                ($claims->iss ?? null) === $emissor,
                401
            );

            // Confirmar o emissor autorizado para a chave de assinatura
            $chaveMicrosoft = collect($keys)->first(
                fn ($key) =>
                    isset($key['kid'], $headers->kid)
                    && $key['kid'] === $headers->kid
            );

            $emissorChave = $chaveMicrosoft['issuer'] ?? null;

            abort_unless(
                is_string($emissorChave)
                && str_replace('{tenantid}', $tenant, $emissorChave) === $emissor,
                401
            );
        }

        // Criar um identificador único para a identidade externa
        $chave = hash('sha256', $emissor.'|'.$claims->sub);
        
        // Impedir a reutilização do token de identidade
        $uso = 'login:'.hash('sha256', Str::beforeLast($token, '.'));

        if (!$cache->add($uso, true, 660)) {

            logger()->warning('Token de identidade reutilizado', [
                'provedor' => $provedor,
            ]);

            abort(401, 'Token de identidade já utilizado.');
        }
        return DB::transaction(function () use ($chave, $claims, $provedor) {
            $id = DB::table('identidades')->where('chave', $chave)->value('utilizador_id');
            if ($id === null) {
                $email = $claims->email ?? '';
                abort_unless(is_string($email) && filter_var($email, FILTER_VALIDATE_EMAIL)
                    && strlen($email) <= 150, 422);
                // Nunca associar uma conta existente por coincidência de email.
                abort_if(Utilizador::where('email', $email)->exists(), 409);
                $user = Utilizador::create([
                    'nome' => Str::substr(trim($claims->name ?? '') ?: 'Artista', 0, 80),
                    'email' => $email, 'perfil' => 'artista', 'estado_conta' => 'ativo',
                    'nivel_id' => DB::table('nivel')->orderBy('ordem')->value('id'),
                    'pontuacao_total' => 0, 'data_registo' => now(),
                ]);
                DB::table('identidades')->insert(['chave' => $chave, 'provedor' => $provedor,
                    'utilizador_id' => $user->getKey()]);
            } else {
                $user = Utilizador::findOrFail($id);
            }
            abort_unless($user->estado_conta === 'ativo'
                && in_array($user->perfil, ['artista', 'administrador'], true), 403);
            $user->update(['ultimo_login' => now()]);
            return ['nome' => $user->nome,
                'token' => $user->createToken($provedor, ['*'], now()->addDays(7))->plainTextToken];
        });
    }
}
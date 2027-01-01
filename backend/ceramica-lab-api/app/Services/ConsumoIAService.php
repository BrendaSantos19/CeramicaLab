<?php

namespace App\Services;

use Illuminate\Contracts\Cache\LockProvider;
use Illuminate\Support\Facades\Cache;
use InvalidArgumentException;
use RuntimeException;

class ConsumoIAService
{
    public function reservar(
        int $utilizadorId,
        string $tipo,
        int $tokens = 0
    ): void {
        if ($tokens < 0) {
            throw new InvalidArgumentException('Reserva de tokens inválida.');
        }
        if ($utilizadorId <= 0) {
            throw new InvalidArgumentException(
                'Utilizador inválido.'
            );
        }

        $limite = match ($tipo) {
            'chat' => config(
                'services.azure_openai.chat_daily_limit'
            ),

            'imagem' => config(
                'services.azure_openai.image_daily_limit'
            ),

            default => throw new InvalidArgumentException(
                'Tipo de pedido de IA inválido.'
            ),
        };

        $limiteGlobal = config(
            'services.azure_openai.global_daily_limit'
        );

        $cache = Cache::store(app()->runningUnitTests() ? 'array' : 'file');

        $store = $cache->getStore();
        if (! ($store instanceof LockProvider)) {
            throw new RuntimeException('Cache sem suporte para bloqueios.');
        }

        $store->lock('ia:controlo-consumo', 10)
            ->block(5, function () use ($cache, $utilizadorId, $tipo, $limite, $limiteGlobal, $tokens) {
                $agora = now('Europe/Lisbon');
                $prefixo = 'ia:'.$agora->toDateString();
                $expiracao = $agora->copy()->addDay()->startOfDay();

                $reservas = [
                    ["$prefixo:global", 1, $limiteGlobal, 'O limite diário de IA da aplicação foi atingido.'],
                    ["$prefixo:$utilizadorId:$tipo", 1, $limite, 'Atingiste o teu limite diário de utilização da IA.'],
                ];
                if ($tokens > 0) {
                    $reservas[] = ["$prefixo:tokens", $tokens, config('services.azure_openai.token_daily_limit'),
                        'O limite diário de tokens da aplicação foi atingido.'];
                }

                $novos = [];
                foreach ($reservas as [$chave, $quantidade, $maximo, $erro]) {
                    $novos[$chave] = $cache->get($chave, 0) + $quantidade;
                    if (! is_int($maximo) || $novos[$chave] > $maximo) {
                        throw new RuntimeException($erro, 429);
                    }
                }

                // Em caso de falha de escrita, impedir o envio mesmo se a reserva ficou parcial.
                foreach ($novos as $chave => $valor) {
                    if (! $cache->put($chave, $valor, $expiracao)) {
                        throw new RuntimeException('Não foi possível registar o consumo da IA.');
                    }
                }
            });
    }
}

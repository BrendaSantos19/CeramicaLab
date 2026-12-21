<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Throwable;

class ImagemStorage
{
    public function guardar(string $path, string $bytes, string $mime): void
    {
        if (str_starts_with($path, 'local/')) {
            abort_unless(Storage::disk('local')->put($path, $bytes), 503, 'Falha ao guardar a imagem.');

            return;
        }

        $this->blob('PUT', $path, $bytes, $mime);
    }

    public function ler(string $path): string
    {
        if (str_starts_with($path, 'local/')) {
            $bytes = Storage::disk('local')->get($path);
            abort_if($bytes === null, 404);

            return $bytes;
        }

        return $this->blob('GET', $path);
    }

    public function remover(string $path): void
    {
        if (str_starts_with($path, 'local/')) {
            Storage::disk('local')->delete($path);

            return;
        }

        $this->blob('DELETE', $path);
    }

    private function blob(string $method, string $path, string $bytes = '', string $mime = ''): string
    {
        $account = config('uploads.account');
        $container = config('uploads.container');
        $sas = ltrim((string) config('uploads.sas'), '?');
        abort_unless(preg_match('/^[a-z0-9]{3,24}$/D', (string) $account)
            && preg_match('/^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$/D', (string) $container)
            && $sas !== '', 503, 'Blob Storage não configurado.');

        $headers = ['x-ms-version' => '2023-11-03'];
        if ($method === 'PUT') {
            $headers += ['x-ms-blob-type' => 'BlockBlob', 'If-None-Match' => '*', 'Content-Type' => $mime];
        }
        try {
            $response = Http::withoutRedirecting()->withOptions(['verify' => config('uploads.ca') ?: true])->timeout(15)->withHeaders($headers)
                ->send($method, "https://{$account}.blob.core.windows.net/{$container}/{$path}?{$sas}",
                    $method === 'PUT' ? ['body' => $bytes] : []);
        } catch (Throwable) {
            // Evitar incluir o URL com a assinatura na mensagem de erro.
            abort(503, 'Blob Storage indisponível.');
        }
        abort_if($response->status() === 404 && $method === 'GET', 404);
        abort_unless($response->successful(), 503, 'Falha no Blob Storage.');

        return $response->body();
    }
}

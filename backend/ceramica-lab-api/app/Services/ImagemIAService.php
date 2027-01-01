<?php

namespace App\Services;

use App\Models\Upload;
use RuntimeException;

class ImagemIAService
{
    private const MAX_BYTES = 2 * 1024 * 1024;

    private const FORMATOS = [
        'image/jpeg',
        'image/png',
        'image/webp',
    ];

    public function __construct(
        private readonly ImagemStorage $storage
    ) {}

    public function preparar(
        int $utilizadorId,
        int $uploadId
    ): array {
        $upload = Upload::where('tipo_upload', 'etapa')
            ->find($uploadId);

        if (
            ! $upload ||
            ! $upload->pertenceA($utilizadorId) ||
            ! $upload->formatoSuportado()
        ) {
            throw new RuntimeException(
                'Fotografia indisponível para avaliação.'
            );
        }

        if (
            $upload->tamanho_bytes <= 0 ||
            $upload->tamanho_bytes > self::MAX_BYTES
        ) {
            throw new RuntimeException(
                'O tamanho da fotografia é inválido.'
            );
        }

        $bytes = $this->storage->ler(
            $upload->caminho
        );

        if (strlen($bytes) !== $upload->tamanho_bytes) {
            throw new RuntimeException('O tamanho recebido difere do registo da fotografia.');
        }

        return $this->prepararConteudo(
            $bytes,
            $upload->mime_type
        );
    }

    public function prepararConteudo(
        string $bytes,
        string $mime
    ): array {
        if (
            $bytes === '' ||
            strlen($bytes) > self::MAX_BYTES
        ) {
            throw new RuntimeException(
                'A fotografia está vazia ou excede o limite permitido.'
            );
        }

        if (! in_array($mime, self::FORMATOS, true)) {
            throw new RuntimeException(
                'Formato de fotografia não suportado.'
            );
        }

        $detetor = new \finfo(FILEINFO_MIME_TYPE);

        $mimeReal = $detetor->buffer($bytes);

        if ($mimeReal !== $mime) {
            throw new RuntimeException(
                'O conteúdo da fotografia é inválido.'
            );
        }

        $dimensoes = @getimagesizefromstring($bytes);

        if (
            $dimensoes === false ||
            $dimensoes[0] < 1 ||
            $dimensoes[1] < 1 ||
            $dimensoes[0] > 8192 ||
            $dimensoes[1] > 8192
        ) {
            throw new RuntimeException(
                'As dimensões da fotografia são inválidas.'
            );
        }

        return [
            'mime' => $mimeReal,
            'largura' => $dimensoes[0],
            'altura' => $dimensoes[1],
            'tamanho_bytes' => strlen($bytes),
            'data_url' => 'data:'.$mimeReal.
                ';base64,'.base64_encode($bytes),
        ];
    }

    public function criarMensagem(
        string $instrucoes,
        array $imagem
    ): array {
        if (
            ! mb_check_encoding($instrucoes, 'UTF-8') || trim($instrucoes) === '' ||
            mb_strlen($instrucoes) > 4000
        ) {
            throw new RuntimeException(
                'As instruções de avaliação são inválidas.'
            );
        }

        $url = $imagem['data_url'] ?? null;
        if (! is_string($url) || strlen($url) > 4 * (int) ceil(self::MAX_BYTES / 3) + 32 ||
            ! preg_match('~^data:(image/(?:jpeg|png|webp));base64,~', $url, $prefixo)) {
            throw new RuntimeException('A imagem preparada é inválida.');
        }

        $bytes = base64_decode(substr($url, strlen($prefixo[0])), true);
        if ($bytes === false || $this->prepararConteudo($bytes, $prefixo[1])['data_url'] !== $url) {
            throw new RuntimeException('A imagem preparada é inválida.');
        }

        return [
            'role' => 'user',
            'content' => [
                [
                    'type' => 'text',
                    'text' => $instrucoes,
                ],
                [
                    'type' => 'image_url',
                    'image_url' => [
                        'url' => $imagem['data_url'],
                        'detail' => 'low',
                    ],
                ],
            ],
        ];
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Upload extends Model
{
    protected $table = 'upload';

    public $timestamps = false;

    protected $hidden = ['caminho'];

    // A tabela original não tem proprietário. Só aceitar caminhos gerados pela API.
    public function pertenceA(int $id): bool
    {
        return str_starts_with($this->caminho, "local/$id/") || str_starts_with($this->caminho, "azure/$id/");
    }

    public static function validarImagem(string $tipo, int $id): \Closure
    {
        return function ($campo, $valor, $falhar) use ($tipo, $id) {
            $upload = self::where('tipo_upload', $tipo)->find($valor);
            if (! $upload || ! $upload->pertenceA($id)) {
                $falhar('Imagem indisponível para esta finalidade.');
            }
        };
    }

    protected $fillable = [
        'caminho',
        'tipo_upload',
        'tamanho_bytes',
        'mime_type',
        'data_upload',
    ];

    protected function casts(): array
    {
        return [
            'tamanho_bytes' => 'integer',
            'data_upload' => 'datetime',
        ];
    }
}

<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SubmissaoEtapa extends Model
{
    protected $table = 'submissao_etapa';

    public $timestamps = false;

    protected $fillable = [
        'submissao_id',
        'upload_id',
        'tipo_etapa',
        'feedback',
        'pontos',
        'data_avaliacao'
    ];

    protected function casts(): array
    {
        return [
        'submissao_id' => 'integer',
        'upload_id' => 'integer',
        'pontos' => 'integer',
        'data_avaliacao' => 'datetime',
        ];
    }

    public function submissao()
    {
        return $this->belongsTo(
            UtilizadorSubmissao::class,
            'submissao_id'
        );
    }

    public function upload()
    {
        return $this->belongsTo(
            Upload::class,
            'upload_id'
        );
    }
}
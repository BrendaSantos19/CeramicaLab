<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Produto extends Model
{
    protected $table = 'produto';

    public $timestamps = false;

    protected $hidden = ['comprador_id', 'transacao_pagamento_id'];

    protected $fillable = [
        'utilizador_id',
        'comprador_id',
        'submissao_id',
        'upload_id',
        'titulo',
        'descricao',
        'preco_final',
        'custo_envio',
        'custo_materiais',
        'estado',
        'transacao_pagamento_id',
        'estado_moderacao',
        'data_criacao'
    ];

    protected function casts(): array
    {
        return [
        'utilizador_id' => 'integer',
        'comprador_id' => 'integer',
        'submissao_id' => 'integer',
        'upload_id' => 'integer',
        'preco_final' => 'decimal:2',
        'custo_envio' => 'decimal:2',
        'custo_materiais' => 'decimal:2',
        'data_criacao' => 'datetime',
        ];
    }

    public function vendedor()
    {
        return $this->belongsTo(Utilizador::class, 'utilizador_id');
    }

    public function comprador()
    {
        return $this->belongsTo(Utilizador::class, 'comprador_id');
    }

    public function submissao()
    {
        return $this->belongsTo(UtilizadorSubmissao::class, 'submissao_id');
    }

    public function upload()
    {
        return $this->belongsTo(Upload::class, 'upload_id');
    }
}
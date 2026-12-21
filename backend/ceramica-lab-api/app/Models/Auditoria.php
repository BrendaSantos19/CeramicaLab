<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Auditoria extends Model
{
    protected $table = 'auditoria';

    public $timestamps = false;

    protected $fillable = [
        'administrador_id',
        'utilizador_id',
        'entidade',
        'entidade_id',
        'acao',
        'data_acao'
    ];

    protected function casts(): array
    {
        return [
        'administrador_id' => 'integer',
        'utilizador_id' => 'integer',
        'entidade_id' => 'integer',
        'data_acao' => 'datetime',
        ];
    }

    public function administrador()
    {
        return $this->belongsTo(Utilizador::class, 'administrador_id');
    }

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class, 'utilizador_id');
    }
}
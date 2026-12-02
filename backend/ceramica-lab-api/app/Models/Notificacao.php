<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Notificacao extends Model
{
    protected $table = 'notificacao';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'remetente_id',
        'tipo',
        'mensagem',
        'lida',
        'data_criacao'
    ];

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }

    public function remetente()
    {
        return $this->belongsTo(Utilizador::class, 'remetente_id');
    }
}
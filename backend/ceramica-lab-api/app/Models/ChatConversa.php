<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ChatConversa extends Model
{
    protected $table = 'chat_conversa';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'submissao_id',
        'data_criacao'
    ];

    protected function casts(): array
    {
        return [
        'utilizador_id' => 'integer',
        'submissao_id' => 'integer',
        'data_criacao' => 'datetime',
        ];
    }

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }

    public function submissao()
    {
        return $this->belongsTo(UtilizadorSubmissao::class, 'submissao_id');
    }

    public function mensagens()
    {
        return $this->hasMany(ChatMensagem::class, 'conversa_id');
    }
}
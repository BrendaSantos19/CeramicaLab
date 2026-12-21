<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ChatMensagem extends Model
{
    protected $table = 'chat_mensagem';

    public $timestamps = false;

    protected $fillable = [
        'conversa_id',
        'remetente',
        'mensagem',
        'data_criacao'
    ];

    protected function casts(): array
    {
        return [
        'conversa_id' => 'integer',
        'data_criacao' => 'datetime',
        ];
    }

    public function conversa()
    {
        return $this->belongsTo(ChatConversa::class, 'conversa_id');
    }
}
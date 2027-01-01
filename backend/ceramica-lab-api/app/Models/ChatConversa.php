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

    // Chamar dentro da transação com o artista bloqueado.
    public static function daPeca(UtilizadorSubmissao $peca): self
    {
        $ids = UtilizadorSubmissao::where('utilizador_id', $peca->utilizador_id)
            ->where('modelo_id', $peca->modelo_id)->select('id');

        return self::where('utilizador_id', $peca->utilizador_id)
            ->whereIn('submissao_id', $ids)->oldest('id')->first()
            ?? self::create(['utilizador_id' => $peca->utilizador_id,
                'submissao_id' => $peca->id, 'data_criacao' => now()]);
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
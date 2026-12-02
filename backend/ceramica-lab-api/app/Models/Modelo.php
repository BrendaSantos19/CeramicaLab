<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Modelo extends Model
{
    protected $table = 'modelo';

    public $timestamps = false;

    protected $fillable = [
        'titulo',
        'descricao',
        'nivel_id',
        'tema_id',
        'card_instrucoes_url',
        'audio_descricao_url',
        'pontuacao_maxima',
    ];

    public function nivel()
    {
        return $this->belongsTo(Nivel::class, 'nivel_id');
    }

    public function tema()
    {
        return $this->belongsTo(Tema::class, 'tema_id');
    }
}
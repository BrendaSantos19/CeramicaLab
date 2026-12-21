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

    protected function casts(): array
    {
        return [
        'nivel_id' => 'integer',
        'tema_id' => 'integer',
        'pontuacao_maxima' => 'integer',
        ];
    }

    public function nivel()
    {
        return $this->belongsTo(Nivel::class, 'nivel_id');
    }

    public function tema()
    {
        return $this->belongsTo(Tema::class, 'tema_id');
    }

    public function submissoes()
    {
        return $this->hasMany(UtilizadorSubmissao::class, 'modelo_id');
    }
}

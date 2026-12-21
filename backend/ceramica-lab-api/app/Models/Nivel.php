<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Nivel extends Model
{
    protected $table = 'nivel';

    public $incrementing = false;

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'pontuacao_minima',
        'pontuacao_maxima',
        'ordem',
    ];

    protected function casts(): array
    {
        return [
        'id' => 'integer',
        'pontuacao_minima' => 'integer',
        'pontuacao_maxima' => 'integer',
        'ordem' => 'integer',
        ];
    }

    public function utilizadores()
    {
        return $this->hasMany(Utilizador::class, 'nivel_id');
    }

    public function modelos()
    {
        return $this->hasMany(Modelo::class, 'nivel_id');
    }
}

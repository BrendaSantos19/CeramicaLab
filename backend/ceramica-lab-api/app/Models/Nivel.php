<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Nivel extends Model
{
    protected $table = 'nivel';

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'pontuacao_minima',
        'pontuacao_maxima',
        'ordem',
    ];

    public function utilizadores()
    {
        return $this->hasMany(Utilizador::class, 'nivel_id');
    }
}
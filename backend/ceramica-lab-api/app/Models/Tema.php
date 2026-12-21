<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Tema extends Model
{
    protected $table = 'tema';

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'descricao',
    ];

    public function modelos()
    {
        return $this->hasMany(Modelo::class, 'tema_id');
    }

    public function utilizadores()
    {
        return $this->belongsToMany(Utilizador::class, 'utilizador_tema', 'tema_id', 'utilizador_id');
    }
}

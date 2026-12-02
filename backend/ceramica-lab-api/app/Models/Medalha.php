<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Medalha extends Model
{
    protected $table = 'medalha';

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'descricao',
        'criterio_desbloqueio',
        'score_necessario',
        'icone'
    ];
}
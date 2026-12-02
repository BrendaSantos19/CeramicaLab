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
}
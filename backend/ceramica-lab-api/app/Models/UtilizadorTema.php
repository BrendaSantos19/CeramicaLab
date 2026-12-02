<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class UtilizadorTema extends Model
{
    protected $table = 'utilizador_tema';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'tema_id'
    ];

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }

    public function tema()
    {
        return $this->belongsTo(Tema::class);
    }
}
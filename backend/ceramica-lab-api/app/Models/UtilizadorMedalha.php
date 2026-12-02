<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class UtilizadorMedalha extends Model
{
    protected $table = 'utilizador_medalha';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'medalha_id',
        'data_atribuicao'
    ];

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }

    public function medalha()
    {
        return $this->belongsTo(Medalha::class);
    }
}
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Utilizador extends Model
{
    protected $table = 'utilizador';

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'email',
        'upload_id',
        'perfil',
        'estado_conta',
        'nivel_id',
        'pontuacao_total',
        'data_registo',
        'ultimo_login',
    ];

    public function nivel()
    {
        return $this->belongsTo(Nivel::class, 'nivel_id');
    }

    public function upload()
    {
        return $this->belongsTo(Upload::class, 'upload_id');
    }
}
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Post extends Model
{
    protected $table = 'post';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'submissao_id',
        'legenda',
        'upload_id',
        'estado_moderacao',
        'data_criacao'
    ];

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }

    public function comentarios()
    {
        return $this->hasMany(Comentario::class);
    }

    public function gostos()
    {
        return $this->hasMany(Gosto::class);
    }
}
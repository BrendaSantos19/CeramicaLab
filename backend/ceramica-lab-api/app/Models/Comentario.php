<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Comentario extends Model
{
    protected $table = 'comentario';

    public $timestamps = false;

    protected $fillable = [
        'post_id',
        'utilizador_id',
        'texto',
        'estado_moderacao',
        'data_criacao'
    ];

    public function post()
    {
        return $this->belongsTo(Post::class);
    }

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class);
    }
}
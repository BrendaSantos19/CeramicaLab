<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Gosto extends Model
{
    protected $table = 'gosto';

    public $timestamps = false;

    protected $fillable = [
        'post_id',
        'utilizador_id',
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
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

    protected function casts(): array
    {
        return [
        'utilizador_id' => 'integer',
        'submissao_id' => 'integer',
        'upload_id' => 'integer',
        'data_criacao' => 'datetime',
        ];
    }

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

    public function upload()
    {
        return $this->belongsTo(Upload::class, 'upload_id');
    }

    public function submissao()
    {
        return $this->belongsTo(UtilizadorSubmissao::class, 'submissao_id');
    }
}

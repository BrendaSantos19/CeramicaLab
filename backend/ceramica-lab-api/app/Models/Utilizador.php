<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

class Utilizador extends Authenticatable
{
    use HasApiTokens;
    protected $table = 'utilizador';

    public $timestamps = false;

    protected $hidden = ['email', 'ultimo_login', 'data_registo', 'estado_conta', 'perfil'];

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

    protected function casts(): array
    {
        return [
        'upload_id' => 'integer',
        'nivel_id' => 'integer',
        'pontuacao_total' => 'integer',
        'data_registo' => 'datetime',
        'ultimo_login' => 'datetime',
        ];
    }

    public function nivel()
    {
        return $this->belongsTo(Nivel::class, 'nivel_id');
    }

    public function upload()
    {
        return $this->belongsTo(Upload::class, 'upload_id');
    }

    public function submissoes()
    {
        return $this->hasMany(UtilizadorSubmissao::class, 'utilizador_id');
    }

    public function posts()
    {
        return $this->hasMany(Post::class, 'utilizador_id');
    }

    public function notificacoes()
    {
        return $this->hasMany(Notificacao::class, 'utilizador_id');
    }

    public function temas()
    {
        return $this->belongsToMany(Tema::class, 'utilizador_tema', 'utilizador_id', 'tema_id');
    }

    public function medalhas()
    {
        return $this->belongsToMany(Medalha::class, 'utilizador_medalha', 'utilizador_id', 'medalha_id')
            ->withPivot('data_atribuicao');
    }
}

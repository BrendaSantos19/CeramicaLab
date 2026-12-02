<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class UtilizadorSubmissao extends Model
{
    protected $table = 'utilizador_submissao';

    public $timestamps = false;

    protected $fillable = [
        'utilizador_id',
        'modelo_id',
        'estado_geral',
        'pontuacao_final',
        'percentagem_conclusao',
        'data_submissao'
    ];

    public function utilizador()
    {
        return $this->belongsTo(Utilizador::class, 'utilizador_id');
    }

    public function modelo()
    {
        return $this->belongsTo(Modelo::class);
    }

    public function etapas()
    {
        return $this->hasMany(SubmissaoEtapa::class, 'submissao_id');
    }
}
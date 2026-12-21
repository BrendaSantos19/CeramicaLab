<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Medalha extends Model
{
    protected $table = 'medalha';

    public $timestamps = false;

    protected $fillable = [
        'nome',
        'descricao',
        'criterio_desbloqueio',
        'score_necessario',
        'icone'
    ];

    protected function casts(): array
    {
        return [
        'score_necessario' => 'integer',
        ];
    }

    public function utilizadores()
    {
        return $this->belongsToMany(Utilizador::class, 'utilizador_medalha', 'medalha_id', 'utilizador_id')
            ->withPivot('data_atribuicao');
    }
}

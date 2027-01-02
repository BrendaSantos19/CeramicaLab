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

    protected function casts(): array
    {
        return [
        'utilizador_id' => 'integer',
        'modelo_id' => 'integer',
        'pontuacao_final' => 'integer',
        'percentagem_conclusao' => 'float',
        'data_submissao' => 'datetime',
        ];
    }

    public static function paraVenda(Utilizador $conta): \Illuminate\Database\Eloquent\Builder
    {
        return self::where('utilizador_id', $conta->getKey())
            ->where('estado_geral', 'Concluido')
            ->whereIn('modelo_id', Modelo::permitidos($conta))
            ->whereNotIn('id', Produto::whereNotNull('submissao_id')
                ->where(fn ($q) => $q->whereNotIn('estado', ['Indisponivel','Vendido'])
                    ->orWhere('estado_moderacao','!=','ativo'))
                ->select('submissao_id'));
    }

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
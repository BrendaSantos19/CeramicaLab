<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Modelo extends Model
{
    protected $table = 'modelo';

    public $timestamps = false;

    protected $fillable = [
        'titulo',
        'descricao',
        'nivel_id',
        'tema_id',
        'card_instrucoes_url',
        'audio_descricao_url',
        'pontuacao_maxima',
    ];

    protected function casts(): array
    {
        return [
        'nivel_id' => 'integer',
        'tema_id' => 'integer',
        'pontuacao_maxima' => 'integer',
        ];
    }

    public static function permitidos(Utilizador $conta)
    {
        $ordem = $conta->nivel?->ordem;
        abort_unless(is_numeric($ordem), 403, 'Nível indisponível.');

        return self::whereHas('nivel', fn ($q) => $q->where('ordem', '<=', $ordem))->select('id');
    }

    public static function verificarAcesso(Utilizador $conta, int $modelo): void
    {
        abort_unless(self::permitidos($conta)->whereKey($modelo)->exists(), 403, 'Ainda não atingiste o nível deste modelo.');
    }

    public function nivel()
    {
        return $this->belongsTo(Nivel::class, 'nivel_id');
    }

    public function tema()
    {
        return $this->belongsTo(Tema::class, 'tema_id');
    }

    public function submissoes()
    {
        return $this->hasMany(UtilizadorSubmissao::class, 'modelo_id');
    }
}

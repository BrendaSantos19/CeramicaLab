<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Seguir extends Model
{
    protected $table = 'seguir';

    public $timestamps = false;

    protected $fillable = [
        'seguidor_id',
        'seguido_id',
        'data_criacao'
    ];

    protected function casts(): array
    {
        return [
        'seguidor_id' => 'integer',
        'seguido_id' => 'integer',
        'data_criacao' => 'datetime',
        ];
    }

    public function seguidor()
    {
        return $this->belongsTo(Utilizador::class, 'seguidor_id');
    }

    public function seguido()
    {
        return $this->belongsTo(Utilizador::class, 'seguido_id');
    }
}
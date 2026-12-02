<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Upload extends Model
{
    protected $table = 'upload';

    public $timestamps = false;

    protected $fillable = [
        'caminho',
        'tipo_upload',
        'tamanho_bytes',
        'mime_type',
        'data_upload',
    ];
}
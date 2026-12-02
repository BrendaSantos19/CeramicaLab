<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CriarSubmissaoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'utilizador_id' => 'required|exists:utilizador,id',
            'modelo_id' => 'required|exists:modelo,id',
        ];
    }
}
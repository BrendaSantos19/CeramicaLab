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
            'utilizador_id' => 'required|integer|exists:utilizador,id,estado_conta,ativo',
            'modelo_id' => 'required|integer|exists:modelo,id',
        ];
    }
}

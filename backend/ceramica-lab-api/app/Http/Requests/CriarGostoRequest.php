<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CriarGostoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'post_id' => 'required|exists:post,id,estado_moderacao,ativo',
            'utilizador_id' => 'required|exists:utilizador,id'
        ];
    }
}
<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class EnviarMensagemRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'utilizador_id' => 'required|exists:utilizador,id',
            'submissao_id' => 'required|exists:utilizador_submissao,id',
            'mensagem' => 'required|string|max:1000'
        ];
    }
}
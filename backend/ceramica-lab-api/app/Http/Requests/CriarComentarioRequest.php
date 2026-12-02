<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CriarComentarioRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'post_id' => 'required|exists:post,id',
            'utilizador_id' => 'required|exists:utilizador,id',
            'texto' => 'required|string|max:1000'
        ];
    }
}
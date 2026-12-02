<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CriarPostRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'utilizador_id' => 'required|exists:utilizador,id',
            'upload_id' => 'required|exists:upload,id',
            'legenda' => 'required|string|max:1000',
            'submissao_id' => 'nullable|exists:utilizador_submissao,id'
        ];
    }
}
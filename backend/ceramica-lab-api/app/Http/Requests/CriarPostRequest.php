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
            'upload_id' => ['bail', 'required', 'integer', 'between:1,2147483647', \App\Models\Upload::validarImagem('publicacao', $this->user()->id)],
            'legenda' => 'required|string|max:1000',
            'submissao_id' => 'nullable|exists:utilizador_submissao,id'
        ];
    }
}
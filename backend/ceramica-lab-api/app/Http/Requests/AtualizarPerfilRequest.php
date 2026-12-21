<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class AtualizarPerfilRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'nome' => 'required|string|max:100',
            'upload_id' => ['bail', 'sometimes', 'integer', 'between:1,2147483647', \App\Models\Upload::validarImagem('perfil', $this->user()->id)],
            'email' => ['required', 'email', 'max:150', Rule::unique('utilizador', 'email')->ignore((int) $this->route('id'))],
        ];
    }

    public function messages(): array
    {
        return [
            'nome.required' => 'O nome é obrigatório.',
            'email.required' => 'O email é obrigatório.',
            'email.email' => 'O email não é válido.',
        ];
    }
}
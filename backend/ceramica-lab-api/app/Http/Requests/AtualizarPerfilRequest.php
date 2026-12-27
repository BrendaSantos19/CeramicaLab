<?php

namespace App\Http\Requests;

use App\Models\Upload;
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
            'nome' => ['required_without:upload_id', 'string', 'max:100'],
            'upload_id' => ['bail', 'sometimes', 'integer', 'between:1,2147483647', Upload::validarImagem('perfil', $this->user()->id)],
            // Clientes antigos podem repetir o email atual, mas nunca alterá-lo.
            'email' => ['sometimes', 'string', Rule::in([$this->user()->email])],
        ];
    }

    public function messages(): array
    {
        return [
            'nome.required_without' => 'Indique o nome ou uma fotografia.',
            'email.in' => 'O email é gerido pelo fornecedor de autenticação.',
        ];
    }
}

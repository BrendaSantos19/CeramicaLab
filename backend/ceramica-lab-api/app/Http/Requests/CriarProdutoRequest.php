<?php

namespace App\Http\Requests;

use App\Models\Upload;
use Illuminate\Foundation\Http\FormRequest;

class CriarProdutoRequest extends FormRequest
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
            'upload_id' => ['bail', 'required', 'integer', 'between:1,2147483647', Upload::validarImagem('produto', $this->user()->id)],
            'whatsapp' => ['required_without:email_contacto', 'nullable', 'string', 'regex:/^\+(?:351[0-9]{9}|(?!351)[1-9][0-9]{7,14})$/D'],
            'email_contacto' => ['required_without:whatsapp', 'nullable', 'email:rfc', 'max:254', 'regex:/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/D'],
            'quantidade' => 'required|integer|between:1,9999',
            'anterior' => 'sometimes|integer|min:1',
            'titulo' => 'required|string|max:150',
            'descricao' => 'nullable|string',
            'preco_final' => 'required|numeric|decimal:0,2|min:0.01|max:99999999.99',
            'custo_envio' => 'required|numeric|decimal:0,2|min:0|max:9999999.99',
            'custo_materiais' => 'required|numeric|decimal:0,2|min:0|max:9999999.99',
        ];
    }
}

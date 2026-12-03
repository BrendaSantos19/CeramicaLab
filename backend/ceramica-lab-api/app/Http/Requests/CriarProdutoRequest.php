<?php

namespace App\Http\Requests;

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
            'upload_id' => 'required|exists:upload,id',
            'titulo' => 'required|string|max:150',
            'descricao' => 'required|string',
            'preco_final' => 'required|numeric|min:0.01',
            'custo_envio' => 'required|numeric|min:0',
            'custo_materiais' => 'required|numeric|min:0'
        ];
    }
}
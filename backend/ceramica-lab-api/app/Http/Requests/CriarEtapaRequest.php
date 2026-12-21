<?php

namespace App\Http\Requests;

use App\Services\AvaliacaoService;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class CriarEtapaRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'submissao_id' => 'required|integer|exists:utilizador_submissao,id',
            'tipo_etapa' => ['required', 'string', Rule::in(AvaliacaoService::ETAPAS)],
            'upload_id' => ['bail', 'required', 'integer', 'between:1,2147483647', \App\Models\Upload::validarImagem('etapa', $this->user()->id)],
        ];
    }
}

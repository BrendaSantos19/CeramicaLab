<?php

namespace App\Http\Requests;

use App\Models\Upload;
use App\Services\AvaliacaoService;
use App\Services\CriteriosAvaliacaoService;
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
            'acabamento' => ['sometimes', 'missing_unless:tipo_etapa,Finalizada', 'required', 'string',
                Rule::in(array_keys(CriteriosAvaliacaoService::ACABAMENTOS))],
            'avaliacao_id' => ['sometimes', 'string', 'size:64'],
            'upload_adicional_id' => ['sometimes', 'bail', 'integer', 'between:1,2147483647', 'different:upload_id', Upload::validarImagem('etapa', $this->user()->id)],
            'upload_id' => ['bail', 'required', 'integer', 'between:1,2147483647', Upload::validarImagem('etapa', $this->user()->id)],
        ];
    }
}

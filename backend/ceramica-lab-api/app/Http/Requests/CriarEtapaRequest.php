<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class CriarEtapaRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'submissao_id' => 'required|exists:utilizador_submissao,id',
            'tipo_etapa' => 'required|string',
            'upload_id' => 'required|exists:upload,id'
        ];
    }
}
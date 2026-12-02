<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class SeguirUtilizadorRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'seguidor_id' => 'required|exists:utilizador,id',
            'seguido_id' => 'required|exists:utilizador,id'
        ];
    }
}
<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class VerifyClienteRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'rut'           => 'nullable|string',
            'numero_cuenta' => 'nullable|string',
            'email'         => 'nullable|email',
        ];
    }
}
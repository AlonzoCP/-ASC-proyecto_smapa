<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreLecturaRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'medidor_id'   => 'required|exists:medidores,id',
            'valor'        => 'required|numeric|min:0',
            'tipo_lectura' => 'nullable|in:Manual,Telemedición,Estimada',
            'origen'       => 'nullable|in:Dispositivo Móvil,Sistema Central,Sensor AMR/AMI',
            'imagen'       => 'nullable|image|mimes:jpeg,png,jpg|max:4096', // Máx 4MB
            'incidencia'   => 'nullable|string',
            'observacion'  => 'nullable|string',
        ];
    }
}
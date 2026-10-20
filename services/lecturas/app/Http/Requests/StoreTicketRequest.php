<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreTicketRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true; // Controlado previamente por sanctum middleware
    }

    public function rules(): array
    {
        return [
            'cliente_id' => 'nullable|exists:clientes,id',
            'cuenta_id'  => 'nullable|exists:cuentas,id',
            'tipo'       => 'required|in:Solicitud,Reclamo,Consulta,Incidencia',
            'categoria'  => 'required|string|max:100',
            'canal'      => 'required|in:Teléfono,Correo Electrónico,Chat en Línea,Sucursal Virtual,Presencial',
            'titulo'     => 'required|string|max:150',
            'descripcion'=> 'required|string|min:10',
            'prioridad'  => 'nullable|in:Baja,Media,Alta,Urgente',
        ];
    }
}
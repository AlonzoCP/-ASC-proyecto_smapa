<?php

namespace App\Http\Controllers;

use App\Models\Notificacion;
use App\Models\Cliente;
use Illuminate\Http\Request;

class NotificacionController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Notificacion::with('cliente');

        if ($user->rol === 'Cliente') {
            $query->whereHas('cliente', function ($q) use ($user) {
                $q->where('email', $user->email);
            });
        }

        return response()->json(['status' => 'success', 'data' => $query->paginate(15)]);
    }

    /**
     * RU 17 y RU 25: Envío Masivo o Individual de Notificaciones y Avisos de Cobro.
     */
    public function enviar(Request $request)
    {
        $request->validate([
            'cliente_id' => 'nullable|exists:clientes,id', // Null = Envío masivo a todos los clientes
            'tipo'       => 'required|in:Cobranza,Mantenimiento,Informativo',
            'canal'      => 'required|in:Correo Electrónico,SMS,Sucursal Virtual',
            'titulo'     => 'required|string|max:150',
            'mensaje'    => 'required|string',
        ]);

        $clientesQuery = Cliente::where('estado', true);

        if ($request->cliente_id) {
            $clientesQuery->where('id', $request->cliente_id);
        }

        $clientes = $clientesQuery->get();
        $notificacionesCreadas = [];

        foreach ($clientes as $cliente) {
            $notificacionesCreadas[] = Notificacion::create([
                'cliente_id'   => $cliente->id,
                'tipo'         => $request->tipo,
                'canal'        => $request->canal,
                'titulo'       => $request->titulo,
                'mensaje'      => $request->mensaje,
                'estado'       => 'Enviado',
                'fecha_envio'  => now(),
            ]);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Notificación enviada exitosamente a ' . count($notificacionesCreadas) . ' cliente(s).',
            'total_enviados' => count($notificacionesCreadas)
        ], 201);
    }
}
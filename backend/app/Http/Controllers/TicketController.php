<?php

namespace App\Http\Controllers;

use App\Models\Ticket;
use App\Http\Requests\StoreTicketRequest;
use Illuminate\Http\Request;

class TicketController extends Controller
{
    /**
     * Listar tickets filtrados por perfil.
     */
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Ticket::with(['cliente', 'cuenta', 'usuario']);

        // Si es cliente, solo retorna los tickets asociados a su cuenta/perfil
        if ($user->rol === 'Cliente') {
            $query->whereHas('cliente', function ($q) use ($user) {
                $q->where('email', $user->email);
            });
        }

        $tickets = $query->orderBy('created_at', 'desc')->paginate(15);

        return response()->json([
            'status' => 'success',
            'data' => $tickets
        ], 200);
    }

    /**
     * Capturar nueva solicitud, reclamo o consulta (RU 03).
     */
    public function store(StoreTicketRequest $request)
    {
        $validated = $request->validated();

        // Autogenerar correlativo único para el ticket
        $correlativo = 'TCK-' . date('Y') . '-' . str_pad(Ticket::count() + 1, 5, '0', STR_PAD_LEFT);
        
        $ticket = new Ticket($validated);
        $ticket->numero_ticket = $correlativo;
        $ticket->usuario_id = $request->user()->id; // Usuario que registra la solicitud
        $ticket->estado = 'Pendiente';
        $ticket->fecha_creacion = now();
        $ticket->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Solicitud/Reclamo ingresado correctamente.',
            'data' => $ticket
        ], 201);
    }

    /**
     * Mostrar detalle de un ticket específico.
     */
    public function show($id)
    {
        $ticket = Ticket::with(['cliente', 'cuenta', 'usuario'])->find($id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket no encontrado.'], 404);
        }

        return response()->json([
            'status' => 'success',
            'data' => $ticket
        ], 200);
    }

    /**
     * Actualizar estado o respuesta del ticket.
     */
    public function update(Request $request, $id)
    {
        $ticket = Ticket::find($id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket no encontrado.'], 404);
        }

        $request->validate([
            'estado' => 'nullable|in:Pendiente,En Proceso,Resuelto,Cerrado',
            'respuesta' => 'nullable|string',
            'departamento_asignado' => 'nullable|string',
            'prioridad' => 'nullable|in:Baja,Media,Alta,Urgente',
        ]);

        $ticket->update($request->only([
            'estado', 
            'respuesta', 
            'departamento_asignado', 
            'prioridad'
        ]));

        if ($request->has('estado') && $request->estado === 'Resuelto') {
            $ticket->fecha_resolucion = now();
            $ticket->save();
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Ticket actualizado correctamente.',
            'data' => $ticket
        ], 200);
    }

    /**
     * Eliminar un ticket (solo admin).
     */
    public function destroy($id)
    {
        $ticket = Ticket::find($id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket no encontrado.'], 404);
        }

        $ticket->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Ticket eliminado.'
        ], 200);
    }
}
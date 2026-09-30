<?php

namespace App\Http\Controllers;

use App\Models\Ticket;
use App\Models\Cliente;
use App\Models\Cuenta;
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
        if ($user instanceof Cliente) {
            $query->where('cliente_id', $user->id);
        }

        $tickets = $query->orderBy('created_at', 'desc')->paginate(15);

        return response()->json([
            'status' => 'success',
            'data' => $tickets
        ], 200);
    }

    /**
     * Capturar nueva solicitud, reclamo o consulta con derivación automática (RU 03 / RU 14).
     */
    public function store(StoreTicketRequest $request)
    {
        $validated = $request->validated();

        if ($request->user() instanceof Cliente) {
            $validated['cliente_id'] = $request->user()->id;

            if (!empty($validated['cuenta_id'])) {
                $ownsAccount = Cuenta::whereKey($validated['cuenta_id'])
                    ->where('cliente_id', $request->user()->id)
                    ->exists();

                if (!$ownsAccount) {
                    return response()->json([
                        'status' => 'error',
                        'message' => 'La cuenta indicada no pertenece al cliente autenticado.',
                    ], 403);
                }
            }
        }

        // RU 14: Matriz de derivación automática entre departamentos internos
        $departamentoAsignado = match ($validated['categoria'] ?? '') {
            'Cobro Excesivo', 'Facturación', 'Ajuste de Cuenta' => 'Departamento de Facturación y Cobranzas',
            'Fuga en Red', 'Baja Presión', 'Calidad de Agua'     => 'Departamento de Operaciones y Redes',
            'Cambio de Medidor', 'Corte y Reposición'          => 'Departamento de Mantenimiento y Terreno',
            default                                            => 'Atención al Cliente General',
        };

        $correlativo = 'TCK-' . date('Y') . '-' . str_pad(Ticket::count() + 1, 5, '0', STR_PAD_LEFT);

        $ticket = new Ticket($validated);
        $ticket->numero_ticket = $correlativo;
        $ticket->usuario_id = $request->user() instanceof Cliente
            ? null
            : $request->user()->id;
        $ticket->departamento_asignado = $departamentoAsignado; // Derivación automática
        $ticket->estado = 'Pendiente';
        $ticket->fecha_creacion = now();
        $ticket->save();

        return response()->json([
            'status' => 'success',
            'message' => 'Solicitud/Reclamo ingresado y derivado automáticamente al área correspondiente.',
            'data' => $ticket
        ], 201);
    }

    /**
     * Mostrar detalle de un ticket específico.
     */
    public function show(Request $request, $id)
    {
        $query = Ticket::with(['cliente', 'cuenta', 'usuario']);

        if ($request->user() instanceof Cliente) {
            $query->where('cliente_id', $request->user()->id);
        }

        $ticket = $query->find($id);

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
        if ($request->user() instanceof Cliente) {
            return response()->json([
                'status' => 'error',
                'message' => 'Los clientes no pueden modificar tickets existentes.',
            ], 403);
        }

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
        if (request()->user() instanceof Cliente) {
            return response()->json([
                'status' => 'error',
                'message' => 'Los clientes no pueden eliminar tickets.',
            ], 403);
        }

        if (request()->user()->rol !== 'Administrador') {
            return response()->json([
                'status' => 'error',
                'message' => 'Solo un Administrador puede eliminar tickets.',
            ], 403);
        }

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

    /**
     * RU 05: Asignar ticket a un departamento interno o usuario técnico.
     */
    public function asignar(Request $request, $id)
    {
        $request->validate([
            'departamento_asignado' => 'required|string|max:100',
            'usuario_id'            => 'nullable|exists:users,id',
            'prioridad'             => 'nullable|in:Baja,Media,Alta,Urgente',
        ]);

        $ticket = Ticket::find($id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket no encontrado.'], 404);
        }

        $ticket->update([
            'departamento_asignado' => $request->departamento_asignado,
            'usuario_id'            => $request->usuario_id ?? $ticket->usuario_id,
            'prioridad'             => $request->prioridad ?? $ticket->prioridad,
            'estado'                => 'En Proceso',
            'fecha_asignacion'      => now(),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Ticket asignado y pasado a estado "En Proceso".',
            'data' => $ticket
        ], 200);
    }

    /**
     * RU 06: Actualizar avance del monitoreo o registrar resolución final.
     */
    public function resolver(Request $request, $id)
    {
        $request->validate([
            'respuesta' => 'required|string|min:5',
            'estado'    => 'required|in:En Proceso,Resuelto,Cerrado',
        ]);

        $ticket = Ticket::find($id);

        if (!$ticket) {
            return response()->json(['message' => 'Ticket no encontrado.'], 404);
        }

        $datosActualizacion = [
            'respuesta' => $request->respuesta,
            'estado'    => $request->estado,
        ];

        if ($request->estado === 'Resuelto') {
            $datosActualizacion['fecha_resolucion'] = now();
        } elseif ($request->estado === 'Cerrado') {
            $datosActualizacion['fecha_cierre'] = now();
        }

        $ticket->update($datosActualizacion);

        return response()->json([
            'status' => 'success',
            'message' => 'Progreso/Resolución de la incidencia registrada correctamente.',
            'data' => $ticket
        ], 200);
    }

    /**
     * RU 06: Monitoreo de estado por número de ticket (público / cliente).
     */
    public function consultarEstado(Request $request, $numero_ticket)
    {
        $query = Ticket::with(['cliente', 'cuenta'])
            ->where('numero_ticket', $numero_ticket);

        if ($request->user() instanceof Cliente) {
            $query->where('cliente_id', $request->user()->id);
        }

        $ticket = $query->first();

        if (!$ticket) {
            return response()->json(['message' => 'No existe registro para el número de ticket ingresado.'], 404);
        }

        return response()->json([
            'status' => 'success',
            'data' => [
                'numero_ticket'         => $ticket->numero_ticket,
                'tipo'                  => $ticket->tipo,
                'titulo'                => $ticket->titulo,
                'estado'                => $ticket->estado,
                'prioridad'             => $ticket->prioridad,
                'departamento_asignado' => $ticket->departamento_asignado,
                'fecha_creacion'        => $ticket->fecha_creacion,
                'fecha_resolucion'      => $ticket->fecha_resolucion,
                'respuesta'             => $ticket->respuesta,
            ]
        ], 200);
    }

}
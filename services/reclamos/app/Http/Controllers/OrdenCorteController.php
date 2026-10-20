<?php

namespace App\Http\Controllers;

use App\Models\OrdenCorte;
use App\Models\Cuenta;
use App\Models\Cliente;
use Illuminate\Http\Request;

class OrdenCorteController extends Controller
{
    public function index(Request $request)
    {
        $query = OrdenCorte::with('cuenta.cliente');

        if ($request->user() instanceof Cliente) {
            $query->whereHas('cuenta', function ($q) use ($request) {
                $q->where('cliente_id', $request->user()->id);
            });
        }

        $ordenes = $query
            ->orderBy('created_at', 'desc')
            ->paginate(15);

        return response()->json(['status' => 'success', 'data' => $ordenes]);
    }

    /**
     * RU 27: Generar Orden de Corte de Suministro por Morosidad.
     */
    public function generarOrdenCorte(Request $request)
    {
        $request->validate([
            'cuenta_id' => 'required|exists:cuentas,id',
            'motivo'    => 'nullable|string',
        ]);

        $cuenta = Cuenta::find($request->cuenta_id);

        if ($cuenta->saldo_actual <= 0) {
            return response()->json([
                'message' => 'La cuenta se encuentra al día. No es posible emitir una orden de corte por morosidad.'
            ], 422);
        }

        $orden = OrdenCorte::create([
            'cuenta_id'        => $cuenta->id,
            'numero_orden'     => 'CRT-' . date('Ym') . '-' . str_pad(OrdenCorte::count() + 1, 5, '0', STR_PAD_LEFT),
            'tipo'             => 'CORTE',
            'motivo'           => $request->motivo ?? 'Morosidad en pago de servicios de agua potable.',
            'estado'           => 'Generada',
            'fecha_generacion' => now(),
            'fecha_programada' => now()->addDays(2)->toDateString(),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Orden de corte por morosidad emitida correctamente.',
            'data' => $orden
        ], 201);
    }
}
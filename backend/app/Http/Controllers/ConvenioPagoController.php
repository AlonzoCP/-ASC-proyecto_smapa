<?php

namespace App\Http\Controllers;

use App\Models\ConvenioPago;
use App\Models\CuotaConvenio;
use App\Models\Cuenta;
use App\Models\Cliente;
use Illuminate\Http\Request;

class ConvenioPagoController extends Controller
{
    /**
     * RU 26: Suscripción y cálculo de convenios de pago en cuotas.
     */
    public function crearConvenio(Request $request)
    {
        $request->validate([
            'cuenta_id'       => 'required|exists:cuentas,id',
            'monto_inicial'   => 'required|numeric|min:0',
            'cantidad_cuotas' => 'required|integer|min:2|max:36',
        ]);

        $cuentaQuery = Cuenta::whereKey($request->cuenta_id);

        if ($request->user() instanceof Cliente) {
            $cuentaQuery->where('cliente_id', $request->user()->id);
        }

        $cuenta = $cuentaQuery->first();

        if (!$cuenta) {
            return response()->json([
                'status' => 'error',
                'message' => 'La cuenta no pertenece al cliente autenticado.',
            ], 403);
        }

        if ($cuenta->saldo_actual <= 0) {
            return response()->json(['message' => 'La cuenta no posee deuda para pactar un convenio.'], 422);
        }

        $montoTotalDeuda = $cuenta->saldo_actual;
        $montoAFinanciar = $montoTotalDeuda - $request->monto_inicial;

        if ($montoAFinanciar <= 0) {
            return response()->json(['message' => 'El pie/monto inicial cubre la totalidad de la deuda.'], 422);
        }

        $valorCuota = round($montoAFinanciar / $request->cantidad_cuotas, 2);

        // 1. Crear Convenio
        $convenio = ConvenioPago::create([
            'cuenta_id'        => $cuenta->id,
            'numero_convenio'  => 'CNV-' . date('Y') . '-' . str_pad(ConvenioPago::count() + 1, 5, '0', STR_PAD_LEFT),
            'fecha_inicio'     => now()->toDateString(),
            'fecha_termino'    => now()->addMonths($request->cantidad_cuotas)->toDateString(),
            'monto_total'      => $montoTotalDeuda,
            'monto_inicial'    => $request->monto_inicial,
            'saldo_pendiente'  => $montoAFinanciar,
            'cantidad_cuotas'  => $request->cantidad_cuotas,
            'estado'           => 'Vigente',
        ]);

        // 2. Generar desglose de Cuotas (CuotaConvenio)
        for ($i = 1; $i <= $request->cantidad_cuotas; $i++) {
            CuotaConvenio::create([
                'convenio_pago_id'  => $convenio->id,
                'numero_cuota'      => $i,
                'fecha_vencimiento' => now()->addMonths($i)->toDateString(),
                'monto'             => $valorCuota,
                'monto_pagado'      => 0.00,
                'saldo'             => $valorCuota,
                'estado'            => 'Pendiente',
            ]);
        }

        return response()->json([
            'status' => 'success',
            'message' => 'Convenio de pago suscrito y cuotas pactadas correctamente.',
            'data' => $convenio->load('cuotas')
        ], 201);
    }
}
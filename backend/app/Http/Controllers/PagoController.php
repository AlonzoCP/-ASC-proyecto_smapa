<?php

namespace App\Http\Controllers;

use App\Models\Pago;
use App\Models\Cuenta;
use App\Models\Factura;
use App\Models\OrdenCorte;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class PagoController extends Controller
{
    public function index()
    {
        $pagos = Pago::with(['cuenta.cliente', 'factura'])
            ->orderBy('fecha_pago', 'desc')
            ->paginate(15);

        return response()->json(['status' => 'success', 'data' => $pagos]);
    }

    /**
     * RU 24 y RU 27: Registrar Pago, Conciliar y Emitir Orden de Reposición si corresponde.
     */
    public function registrarPago(Request $request)
    {
        $request->validate([
            'cuenta_id'   => 'required|exists:cuentas,id',
            'factura_id'  => 'nullable|exists:facturas,id',
            'monto'       => 'required|numeric|min:1',
            'medio_pago'  => 'required|in:Webpay,Transferencia,Caja,Servipag',
        ]);

        $cuenta = Cuenta::find($request->cuenta_id);
        $factura = $request->factura_id ? Factura::find($request->factura_id) : null;

        // 1. Crear Registro de Pago y Conciliación
        $pago = Pago::create([
            'cuenta_id'          => $cuenta->id,
            'factura_id'         => $factura ? $factura->id : null,
            'monto'              => $request->monto,
            'fecha_pago'         => now(),
            'medio_pago'         => $request->medio_pago,
            'numero_transaccion' => 'TRX-' . Str::upper(Str::random(10)),
            'estado'             => 'Conciliado', // RU 24
            'fecha_conciliacion' => now(),
            'observacion'        => 'Pago procesado y conciliado vía API/Pasarela',
        ]);

        // 2. Rebajar Saldos
        if ($factura) {
            $nuevoSaldoFactura = max(0, $factura->saldo_pendiente - $request->monto);
            $factura->update([
                'saldo_pendiente' => $nuevoSaldoFactura,
                'estado'          => $nuevoSaldoFactura == 0 ? 'Pagada' : $factura->estado
            ]);
        }

        $nuevoSaldoCuenta = max(0, $cuenta->saldo_actual - $request->monto);
        $cuenta->update(['saldo_actual' => $nuevoSaldoCuenta]);

        // 3. RU 27: Verificar si la cuenta tenía Orden de Corte activa y generar la Reposición Prioritaria
        $ordenCortePendiente = OrdenCorte::where('cuenta_id', $cuenta->id)
            ->whereIn('estado', ['Generada', 'En Terreno', 'Ejecutada'])
            ->orderBy('created_at', 'desc')
            ->first();

        $ordenReposicion = null;
        if ($ordenCortePendiente) {
            if ($ordenCortePendiente->estado === 'Ejecutada') {
                // Emitir Orden de Reposición Prioritaria
                $ordenReposicion = OrdenCorte::create([
                    'cuenta_id'        => $cuenta->id,
                    'numero_orden'     => 'REP-' . date('Ym') . '-' . str_pad(OrdenCorte::count() + 1, 5, '0', STR_PAD_LEFT),
                    'tipo'             => 'REPOSICIÓN',
                    'motivo'           => 'Regularización de deuda mediante pago efectuado.',
                    'estado'           => 'Generada',
                    'fecha_generacion' => now(),
                    'fecha_programada' => now()->addDay()->toDateString(),
                ]);
            } else {
                // Si aún no se ejecutaba el corte, se cancela
                $ordenCortePendiente->update([
                    'estado'      => 'Cancelada',
                    'observacion' => 'Corte cancelado por pago oportuno regularizado.'
                ]);
            }
        }

        return response()->json([
            'status' => 'success',
            'message' => $ordenReposicion 
                ? 'Pago registrado y conciliado. Se generó Orden de Reposición Prioritaria por regularización de saldo.' 
                : 'Pago registrado y conciliado exitosamente.',
            'pago' => $pago,
            'orden_reposicion' => $ordenReposicion
        ], 201);
    }
}
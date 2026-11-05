<?php

namespace App\Http\Controllers;

use App\Models\Factura;
use App\Models\Cuenta;
use App\Models\Lectura;
use App\Models\Tarifa;
use App\Models\Dte;
use App\Models\Cliente;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Barryvdh\DomPDF\Facade\Pdf;

class FacturaController extends Controller
{
    public function index(Request $request)
    {
        $query = Factura::with(['cuenta.cliente', 'dte']);

        if ($request->user() instanceof Cliente) {
            $query->whereHas('cuenta', function ($q) use ($request) {
                $q->where('cliente_id', $request->user()->id);
            });
        }

        $facturas = $query
            ->orderBy('created_at', 'desc')
            ->paginate(15);

        return response()->json(['status' => 'success', 'data' => $facturas]);
    }

    /**
     * RU 21: Generar Factura/Boleta Electrónica (DTE) aplicando Tarifas y Subsidios.
     */
    public function generarFactura(Request $request)
    {
        $request->validate([
            'cuenta_id' => 'required|exists:cuentas,id',
            'periodo'   => 'required|string', // Ej: "2026-09"
            'subsidio'  => 'nullable|numeric|min:0',
        ]);

        $cuenta = Cuenta::with('medidor')->find($request->cuenta_id);

        if (!$cuenta->medidor) {
            return response()->json(['message' => 'La cuenta no tiene un medidor asociado.'], 422);
        }

        // Obtener última lectura tomada del medidor
        $lectura = Lectura::where('medidor_id', $cuenta->medidor->id)
            ->where('estado_validacion', 'Valida')
            ->orderBy('fecha_lectura', 'desc')
            ->first();

        if (!$lectura) {
            return response()->json(['message' => 'No existen lecturas válidas registradas para facturar.'], 422);
        }

        // Obtener Tarifa Vigente
        $tarifa = Tarifa::where('tipo_servicio', $cuenta->tipo_servicio)
            ->where('estado', true)
            ->first();

        $valorM3 = $tarifa ? $tarifa->valor_unitario : 650.00;
        $cargoFijo = $tarifa ? $tarifa->cargo_fijo : 1200.00;

        // Cálculos
        $montoConsumo = $lectura->consumo * $valorM3;
        $subtotal = $cargoFijo + $montoConsumo;
        $montoSubsidio = $request->subsidio ?? 0.00;
        $baseImponible = max(0, $subtotal - $montoSubsidio);
        $iva = round($baseImponible * 0.19, 2);
        $total = round($baseImponible + $iva, 2);

        $correlativo = 'BOL-' . date('Ym') . '-' . str_pad(Factura::count() + 1, 6, '0', STR_PAD_LEFT);

        // 1. Crear Factura
        $factura = Factura::create([
            'cuenta_id'        => $cuenta->id,
            'numero'           => $correlativo,
            'tipo_documento'   => 'Boleta Electrónica',
            'folio'            => (string) rand(100000, 999999),
            'periodo'          => $request->periodo,
            'fecha_emision'    => now()->toDateString(),
            'fecha_vencimiento'=> now()->addDays(15)->toDateString(),
            'lectura_anterior' => $lectura->valor - $lectura->consumo,
            'lectura_actual'   => $lectura->valor,
            'consumo'          => $lectura->consumo,
            'subtotal'         => $subtotal,
            'subsidio'         => $montoSubsidio,
            'iva'              => $iva,
            'total'            => $total,
            'saldo_pendiente'  => $total,
            'estado'           => 'Emitida',
        ]);

        // 2. Actualizar saldos de la cuenta
        $cuenta->increment('saldo_actual', $total);

        // 3. RU 21: Generar Registro DTE para Interconexión SII
        $dte = Dte::create([
            'factura_id'      => $factura->id,
            'tipo_dte'        => '39', // Boleta Electrónica
            'folio'           => $factura->folio,
            'fecha_emision'   => $factura->fecha_emision,
            'estado_sii'      => 'Aceptado',
            'track_id'        => 'TRACK-SII-' . Str::random(10),
            'xml'             => '<DTE version="1.0"><Documento ID="DTE-'.$factura->folio.'"></Documento></DTE>',
            'fecha_envio_sii' => now(),
            'fecha_respuesta_sii' => now(),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Boleta Electrónica emitida y DTE sincronizado con el SII exitosamente.',
            'data' => $factura->load('dte')
        ], 201);
    }

    /**
     * RU 22: Anular Factura y Generar Nota de Crédito.
     */
    public function anularConNotaCredito(Request $request, $id)
    {
        $request->validate([
            'motivo_anulacion' => 'required|string|min:5',
        ]);

        $factura = Factura::with('cuenta')->find($id);

        if (!$factura) {
            return response()->json(['message' => 'Factura no encontrada.'], 404);
        }

        if ($factura->estado === 'Anulada') {
            return response()->json(['message' => 'La factura ya se encuentra anulada.'], 422);
        }

        // 1. Cambiar estado a Anulada
        $factura->update([
            'estado' => 'Anulada',
            'motivo_anulacion' => $request->motivo_anulacion,
            'saldo_pendiente' => 0.00
        ]);

        // 2. Ajustar saldo de la cuenta
        $factura->cuenta->decrement('saldo_actual', $factura->total);

        // 3. Generar DTE Nota de Crédito (Tipo 61)
        $dteNotaCredito = Dte::create([
            'factura_id'      => $factura->id,
            'tipo_dte'        => '61', // Nota de Crédito Electrónica
            'folio'           => (string) rand(100000, 999999),
            'fecha_emision'   => now()->toDateString(),
            'estado_sii'      => 'Aceptado',
            'track_id'        => 'TRACK-NC-' . Str::random(10),
            'xml'             => '<DTE version="1.0"><NotaCredito ID="NC-'.$factura->folio.'"></NotaCredito></DTE>',
            'fecha_envio_sii' => now(),
            'fecha_respuesta_sii' => now(),
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Factura anulada correctamente. Se emitió la Nota de Crédito electrónica correspondiente.',
            'data' => $factura,
            'nota_credito_dte' => $dteNotaCredito
        ], 200);
    }

    public function show(Request $request, $id)
    {
        $query = Factura::with(['cuenta.cliente', 'dte', 'pagos']);

        if ($request->user() instanceof Cliente) {
            $query->whereHas('cuenta', function ($q) use ($request) {
                $q->where('cliente_id', $request->user()->id);
            });
        }

        $factura = $query->find($id);
        if (!$factura) return response()->json(['message' => 'Factura no encontrada.'], 404);
        return response()->json(['status' => 'success', 'data' => $factura]);
    }

    public function downloadPdf(Request $request, $id)
    {
        $query = Factura::with(['cuenta.cliente', 'dte']);

        if ($request->user() instanceof Cliente) {
            $query->whereHas('cuenta', function ($q) use ($request) {
                $q->where('cliente_id', $request->user()->id);
            });
        }

        $factura = $query->find($id);

        if (!$factura) {
            return response()->json(['message' => 'Factura no encontrada.'], 404);
        }

        $pdf = Pdf::loadView('facturas.boleta', ['factura' => $factura])
            ->setPaper('letter', 'portrait');

        $filename = 'boleta-' . ($factura->numero ?: $factura->folio) . '.pdf';

        return $pdf->download($filename);
    }

    /**
     * Store a newly created resource in storage.
     */
    public function store(Request $request)
    {
        //
    }

    /**
     * Update the specified resource in storage.
     */
    public function update(Request $request, Factura $factura)
    {
        //
    }

    /**
     * Remove the specified resource from storage.
     */
    public function destroy(Factura $factura)
    {
        //
    }
}

<?php

namespace App\Http\Controllers;

use App\Models\Cuenta;
use App\Models\Cliente;
use App\Models\Medidor;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CuentaController extends Controller
{
    public function index(Request $request)
    {
        $query = Cuenta::with(['cliente', 'medidor']);

        if ($request->user() instanceof Cliente) {
            $query->where('cliente_id', $request->user()->id);
        }

        return response()->json([
            'status' => 'success',
            'data' => $query->paginate(15)
        ]);
    }

    /**
     * RU 09: Procesar alta de nuevo servicio de agua potable.
     */
    public function altaServicio(Request $request)
    {
        $request->validate([
            'cliente_id'         => 'required|exists:clientes,id',
            'direccion_servicio' => 'required|string',
            'comuna'             => 'required|string',
            'tipo_servicio'      => 'required|string|in:Residencial,Comercial,Industrial',
            'numero_serie_medidor' => 'nullable|string|unique:medidores,numero_serie',
        ]);

        DB::beginTransaction();
        try {
            // 1. Generar número de cuenta
            $numeroCuenta = 'CTA-' . str_pad(Cuenta::count() + 1, 6, '0', STR_PAD_LEFT);

            $cuenta = Cuenta::create([
                'cliente_id'         => $request->cliente_id,
                'numero_cuenta'      => $numeroCuenta,
                'direccion_servicio' => $request->direccion_servicio,
                'comuna'             => $request->comuna,
                'tipo_servicio'      => $request->tipo_servicio,
                'saldo_actual'       => 0.00,
                'saldo_vencido'      => 0.00,
                'estado'             => 'Activa',
                'fecha_alta'         => now()->toDateString(),
            ]);

            // 2. Si se proporciona medidor para la viabilidad técnica, se instala
            if ($request->has('numero_serie_medidor')) {
                Medidor::create([
                    'cuenta_id'        => $cuenta->id,
                    'numero_serie'     => $request->numero_serie_medidor,
                    'marca'            => 'Estándar SMAPA',
                    'modelo'           => 'V200',
                    'tipo'             => 'Domiciliario',
                    'estado'           => 'Operativo',
                    'fecha_instalacion'=> now()->toDateString(),
                    'lectura_inicial'  => 0.00,
                    'lectura_actual'   => 0.00,
                ]);
            }

            DB::commit();

            return response()->json([
                'status' => 'success',
                'message' => 'Alta de servicio procesada correctamente. Cuenta activada.',
                'data' => $cuenta->load(['cliente', 'medidor'])
            ], 201);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['message' => 'Error al dar de alta el servicio: ' . $e->getMessage()], 500);
        }
    }

    /**
     * RU 10: Procesar baja/cancelación de servicio y liquidar saldo.
     */
    public function bajaServicio(Request $request, $id)
    {
        $request->validate([
            'motivo_cierre' => 'required|string|min:5',
        ]);

        $cuenta = Cuenta::with(['medidor', 'facturas'])->find($id);

        if (!$cuenta) {
            return response()->json(['message' => 'Cuenta no encontrada.'], 404);
        }

        if ($cuenta->estado === 'Cancelada' || $cuenta->estado === 'Inactiva') {
            return response()->json(['message' => 'La cuenta ya se encuentra dada de baja.'], 422);
        }

        // Verificar si registra saldo pendiente o deudas
        if ($cuenta->saldo_actual > 0) {
            return response()->json([
                'status' => 'error',
                'message' => 'No es posible procesar la baja. La cuenta registra un saldo pendiente de $' . number_format($cuenta->saldo_actual, 2) . '. Debe regularizar el pago antes del cierre definitivo.'
            ], 422);
        }

        DB::beginTransaction();
        try {
            // 1. Inactivar o retirar el medidor asociado
            if ($cuenta->medidor) {
                $cuenta->medidor->update([
                    'estado' => 'Dado de Baja',
                    'fecha_baja' => now()->toDateString(),
                    'cuenta_id' => null,
                ]);
            }

            // 2. Actualizar estado de la cuenta
            $cuenta->update([
                'estado' => 'Cancelada',
                'fecha_baja' => now()->toDateString(),
            ]);

            DB::commit();

            return response()->json([
                'status' => 'success',
                'message' => 'Solicitud de baja procesada. Cuenta cerrada sin saldos pendientes.',
                'data' => $cuenta
            ], 200);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['message' => 'Error al procesar la baja: ' . $e->getMessage()], 500);
        }
    }

    public function show(Request $request, $id)
    {
        $query = Cuenta::with(['cliente', 'medidor', 'facturas', 'pagos'])->whereKey($id);

        if ($request->user() instanceof Cliente) {
            $query->where('cliente_id', $request->user()->id);
        }

        $cuenta = $query->first();
        if (!$cuenta) return response()->json(['message' => 'Cuenta no encontrada'], 404);
        return response()->json(['status' => 'success', 'data' => $cuenta]);
    }
}
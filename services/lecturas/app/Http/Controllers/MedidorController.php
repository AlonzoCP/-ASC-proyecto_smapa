<?php

namespace App\Http\Controllers;

use App\Models\Lectura;
use App\Models\Medidor;
use App\Models\HistorialMedidor;
use App\Models\Cuenta;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MedidorController extends Controller
{
    public function index()
    {
        $medidores = Medidor::with(['cuenta.cliente'])
            ->orderBy('created_at', 'desc')
            ->paginate(15);

        return response()->json(['status' => 'success', 'data' => $medidores]);
    }

    public function buscar(Request $request)
    {
        $request->validate(['codigo' => 'required|string|min:2|max:100']);

        $medidor = Medidor::with(['cuenta.cliente'])
            ->where('numero_serie', trim($request->codigo))
            ->first();

        if (!$medidor) {
            return response()->json([
                'status' => 'error',
                'message' => 'No se encontró un medidor con ese código.',
            ], 404);
        }

        // Promedio de consumo de las lecturas válidas: la pantalla de terreno
        // lo muestra como referencia antes de confirmar la lectura
        $medidor->promedio_historico = round((float) Lectura::where('medidor_id', $medidor->id)
            ->where('estado_validacion', 'Valida')
            ->avg('consumo'), 1);

        return response()->json(['status' => 'success', 'data' => $medidor]);
    }

    /**
     * RU 30: Alta de nuevo medidor al parque.
     */
    public function store(Request $request)
    {
        $request->validate([
            'cuenta_id'        => 'nullable|exists:cuentas,id',
            'numero_serie'     => 'required|string|unique:medidores,numero_serie',
            'marca'            => 'required|string',
            'modelo'           => 'required|string',
            'tipo'             => 'required|string',
            'lectura_inicial'  => 'required|numeric|min:0',
            'fecha_instalacion'=> 'required|date',
        ]);

        DB::beginTransaction();
        try {
            $medidor = Medidor::create([
                'cuenta_id'        => $request->cuenta_id,
                'numero_serie'     => $request->numero_serie,
                'marca'            => $request->marca,
                'modelo'           => $request->modelo,
                'tipo'             => $request->tipo,
                'estado'           => 'Operativo',
                'fecha_instalacion'=> $request->fecha_instalacion,
                'lectura_inicial'  => $request->lectura_inicial,
                'lectura_actual'   => $request->lectura_inicial,
            ]);

            // Registrar movimiento en el Historial
            HistorialMedidor::create([
                'medidor_id'     => $medidor->id,
                'cuenta_id'      => $request->cuenta_id,
                'usuario_id'     => $request->user()->id,
                'tipo_movimiento'=> 'ALTA',
                'fecha'          => now(),
                'lectura_inicio' => $request->lectura_inicial,
                'observacion'    => 'Ingreso y alta de medidor nuevo al parque.',
            ]);

            DB::commit();

            return response()->json([
                'status' => 'success',
                'message' => 'Medidor dado de alta correctamente en el inventario.',
                'data' => $medidor
            ], 201);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['message' => 'Error al dar de alta el medidor: ' . $e->getMessage()], 500);
        }
    }

    /**
     * RU 30: Reemplazo de medidor en terreno (Lectura término / Lectura inicio).
     */
    public function reemplazar(Request $request, $id)
    {
        $request->validate([
            'lectura_termino_retirado' => 'required|numeric|min:0',
            'numero_serie_nuevo'       => 'required|string|unique:medidores,numero_serie',
            'marca_nuevo'              => 'required|string',
            'modelo_nuevo'             => 'required|string',
            'tipo_nuevo'               => 'required|string',
            'lectura_inicio_nuevo'     => 'required|numeric|min:0',
            'motivo_reemplazo'         => 'required|string',
        ]);

        $medidorAntiguo = Medidor::find($id);

        if (!$medidorAntiguo) {
            return response()->json(['message' => 'Medidor no encontrado.'], 404);
        }

        if ($medidorAntiguo->estado === 'Dado de Baja') {
            return response()->json(['message' => 'El medidor ya se encuentra de baja.'], 422);
        }

        DB::beginTransaction();
        try {
            $cuentaId = $medidorAntiguo->cuenta_id;

            // 1. Dar de baja el medidor antiguo
            $medidorAntiguo->update([
                'estado'         => 'Dado de Baja',
                'fecha_baja'     => now()->toDateString(),
                'lectura_actual' => $request->lectura_termino_retirado,
                'cuenta_id'      => null, // Se desvincula de la cuenta activa
            ]);

            // Historial de Baja
            HistorialMedidor::create([
                'medidor_id'     => $medidorAntiguo->id,
                'cuenta_id'      => $cuentaId,
                'usuario_id'     => $request->user()->id,
                'tipo_movimiento'=> 'BAJA',
                'fecha'          => now(),
                'lectura_termino'=> $request->lectura_termino_retirado,
                'observacion'    => 'Retiro de terreno por reemplazo. Motivo: ' . $request->motivo_reemplazo,
            ]);

            // 2. Dar de alta e instalar el medidor nuevo en la misma cuenta
            $medidorNuevo = Medidor::create([
                'cuenta_id'        => $cuentaId,
                'numero_serie'     => $request->numero_serie_nuevo,
                'marca'            => $request->marca_nuevo,
                'modelo'           => $request->modelo_nuevo,
                'tipo'             => $request->tipo_nuevo,
                'estado'           => 'Operativo',
                'fecha_instalacion'=> now()->toDateString(),
                'lectura_inicial'  => $request->lectura_inicio_nuevo,
                'lectura_actual'   => $request->lectura_inicio_nuevo,
            ]);

            // Historial de Reemplazo / Alta
            HistorialMedidor::create([
                'medidor_id'     => $medidorNuevo->id,
                'cuenta_id'      => $cuentaId,
                'usuario_id'     => $request->user()->id,
                'tipo_movimiento'=> 'REEMPLAZO',
                'fecha'          => now(),
                'lectura_inicio' => $request->lectura_inicio_nuevo,
                'observacion'    => 'Instalación en terreno por reemplazo de medidor N° ' . $medidorAntiguo->numero_serie,
            ]);

            DB::commit();

            return response()->json([
                'status' => 'success',
                'message' => 'Reemplazo de medidor en terreno completado exitosamente.',
                'medidor_retirado' => $medidorAntiguo,
                'medidor_instalado' => $medidorNuevo
            ], 200);

        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json(['message' => 'Error al procesar el reemplazo: ' . $e->getMessage()], 500);
        }
    }

    /**
     * RU 30: Registro de Calibración de Medidor.
     */
    public function calibrar(Request $request, $id)
    {
        $request->validate([
            'fecha_calibracion' => 'required|date',
            'observacion'       => 'required|string',
        ]);

        $medidor = Medidor::find($id);

        if (!$medidor) {
            return response()->json(['message' => 'Medidor no encontrado.'], 404);
        }

        $medidor->update([
            'fecha_ultima_calibracion' => $request->fecha_calibracion,
        ]);

        // Registrar evento en historial
        HistorialMedidor::create([
            'medidor_id'     => $medidor->id,
            'cuenta_id'      => $medidor->cuenta_id,
            'usuario_id'     => $request->user()->id,
            'tipo_movimiento'=> 'CALIBRACIÓN',
            'fecha'          => now(),
            'observacion'    => 'Calibración técnica en laboratorio/terreno: ' . $request->observacion,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Registro de calibración actualizado correctamente.',
            'data' => $medidor
        ], 200);
    }

    /**
     * RU 30: Consultar Historial de Movimientos de un Medidor.
     */
    public function historial($id)
    {
        $historial = HistorialMedidor::with(['usuario', 'cuenta'])
            ->where('medidor_id', $id)
            ->orderBy('fecha', 'desc')
            ->get();

        return response()->json([
            'status' => 'success',
            'data' => $historial
        ], 200);
    }

    public function show($id)
    {
        $medidor = Medidor::with(['cuenta.cliente', 'lecturas'])->find($id);
        if (!$medidor) return response()->json(['message' => 'Medidor no encontrado.'], 404);
        return response()->json(['status' => 'success', 'data' => $medidor]);
    }
}
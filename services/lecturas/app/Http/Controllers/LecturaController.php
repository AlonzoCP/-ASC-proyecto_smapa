<?php

namespace App\Http\Controllers;

use App\Models\Lectura;
use App\Models\Medidor;
use App\Http\Requests\StoreLecturaRequest;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\Redis;

class LecturaController extends Controller
{
    public function index()
    {
        $lecturas = Lectura::with(['medidor.cuenta.cliente', 'usuario'])
            ->orderBy('fecha_lectura', 'desc')
            ->paginate(15);

        return response()->json(['status' => 'success', 'data' => $lecturas]);
    }

    /**
     * RU 18, RU 19, RU 20: Registro de Lecturas con Validación y Algoritmo Atípico.
     */
    public function store(StoreLecturaRequest $request)
    {
        $medidor = Medidor::find($request->medidor_id);

        // 1. Obtener la última lectura registrada para calcular consumo actual
        $ultimaLectura = Lectura::where('medidor_id', $medidor->id)
            ->orderBy('fecha_lectura', 'desc')
            ->first();

        $lecturaAnteriorValor = $ultimaLectura ? $ultimaLectura->valor : $medidor->lectura_inicial;
        
        // Consumo = Lectura Actual Ingresada - Lectura Anterior
        $consumoActual = $request->valor - $lecturaAnteriorValor;

        if ($consumoActual < 0) {
            return response()->json([
                'status' => 'error',
                'message' => 'La lectura ingresada es menor a la lectura anterior (' . $lecturaAnteriorValor . ' m3).'
            ], 422);
        }

        // 2. RU 20: Algoritmo de Detección de Consumos Atípicos
        $promedioHistorico = Lectura::where('medidor_id', $medidor->id)->avg('consumo');
        $esAtipica = false;

        if ($promedioHistorico && $promedioHistorico > 0) {
            // Se marca atípica si supera el 100% de incremento o cae por debajo del 70% del promedio
            if ($consumoActual > ($promedioHistorico * 2.0) || $consumoActual < ($promedioHistorico * 0.3)) {
                $esAtipica = true;
            }
        }

        // 3. RU 18: Procesamiento de carga de evidencia fotográfica
        $rutaImagen = null;
        if ($request->hasFile('imagen')) {
            $rutaImagen = $request->file('imagen')->store('lecturas', 'public');
        }

        // 4. Guardar Lectura
        $lectura = Lectura::create([
            'medidor_id'        => $medidor->id,
            'usuario_id'        => $request->user()->id,
            'fecha_lectura'     => now(),
            'valor'             => $request->valor,
            'consumo'           => $consumoActual,
            'tipo_lectura'      => $request->tipo_lectura ?? 'Manual',
            'origen'            => $request->origen ?? 'Dispositivo Móvil',
            'imagen'            => $rutaImagen,
            'incidencia'        => $request->incidencia,
            'observacion'       => $request->observacion,
            'estado_validacion' => $esAtipica ? 'Pendiente Revisión' : 'Valida',
            'es_atipica'        => $esAtipica,
        ]);

        // Actualizar la lectura actual en la ficha del Medidor
        $medidor->update(['lectura_actual' => $request->valor]);

        // Publicar evento de creacion hacia Redis al guardar lectura
        try {
            Redis::publish('lecturas', json_encode([
                'evento' => 'lectura_creada',
                'lectura_id' => $lectura->id,
                'medidor_id' => $medidor->id,
                'usuario_id' => $request->user()->id,
                'fecha_lectura' => now(),
                'valor' => $request->valor,
                'consumo' => $consumoActual,
                'es_atipica' => $esAtipica
            ]));
        } catch (\Exception $e) {
            // Manejar error de publicación si es necesario
        }

        return response()->json([
            'status' => 'success',
            'message' => $esAtipica 
                ? 'Lectura registrada. ¡ALERTA! Se detectó un consumo atípico fuera del promedio histórico.' 
                : 'Lectura registrada y validada correctamente.',
            'data' => $lectura,
            'promedio_historico_m3' => round($promedioHistorico, 2)
        ], 201);
    }

    public function show($id)
    {
        $lectura = Lectura::with(['medidor', 'usuario'])->find($id);
        if (!$lectura) return response()->json(['message' => 'Lectura no encontrada.'], 404);
        return response()->json(['status' => 'success', 'data' => $lectura]);
    }

    /**
     * Update the specified resource in storage.
     */
    public function update(Request $request, Lectura $lectura)
    {
        $lectura->update($request->all());
        return response()->json(['status' => 'success', 'data' => $lectura]);
    }

    /**
     * Remove the specified resource from storage.
     */
    public function destroy(Lectura $lectura)
    {
        // Eliminar evidencia fotográfica si existe
        if ($lectura->imagen) {
            Storage::disk('public')->delete($lectura->imagen);
        }

        $lectura->delete();
        return response()->json(['status' => 'success', 'message' => 'Lectura eliminada correctamente.']);
    }
}

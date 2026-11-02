<?php

namespace App\Services;

use App\Models\Lectura;
use App\Models\Medidor;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * RU 20 - Detección de consumos atípicos con IA.
 *
 * Consulta al servicio de IA (ai-service, Isolation Forest), que considera
 * la estación del año y el historial propio del medidor. Si la IA no
 * responde a tiempo, se aplica la regla anterior (doble del promedio o
 * menos del 30 %): registrar una lectura NUNCA depende de la IA.
 */
class DetectorConsumo
{
    /** Lecturas previas que se envían a la IA (un año). */
    private const HISTORIAL = 12;

    public function evaluar(Medidor $medidor, float $consumo): array
    {
        // Solo lecturas válidas: una lectura atípica pendiente de revisión (por
        // ejemplo, una fuga) no debe pasar a formar parte de "lo normal"
        $previas = Lectura::where('medidor_id', $medidor->id)
            ->where('estado_validacion', 'Valida')
            ->orderBy('fecha_lectura', 'desc')
            ->limit(self::HISTORIAL)
            ->get(['consumo', 'fecha_lectura']);

        $url = config('services.ia.url');
        if ($url) {
            try {
                $respuesta = Http::timeout((float) config('services.ia.timeout', 2))
                    ->acceptJson()
                    ->post(rtrim($url, '/') . '/v1/consumo/evaluar', [
                        'medidor_id' => $medidor->id,
                        'consumo'    => round($consumo, 2),
                        'mes'        => (int) now()->month,
                        'historial'  => $previas->reverse()->values()->map(fn ($l) => [
                            'consumo' => max(0, (float) $l->consumo),
                            'mes'     => (int) $l->fecha_lectura->month,
                        ])->all(),
                    ]);

                if ($respuesta->successful()) {
                    $r = $respuesta->json();
                    return [
                        'es_atipica' => (bool) $r['es_atipica'],
                        'puntaje'    => $r['puntaje'] ?? null,
                        'esperado'   => $r['consumo_esperado'] ?? null,
                        'motivo'     => $r['motivo'] ?? null,
                        'modelo'     => $r['modelo'] ?? 'ia',
                    ];
                }
                Log::warning('ai-service respondió con error; se usa la regla de promedio', ['http' => $respuesta->status()]);
            } catch (\Throwable $e) {
                Log::warning('ai-service no disponible; se usa la regla de promedio', ['error' => $e->getMessage()]);
            }
        }

        return $this->reglaPromedio($previas->avg('consumo'), $consumo);
    }

    /** Regla original de SMAPA: respaldo cuando la IA no está disponible. */
    private function reglaPromedio(?float $promedio, float $consumo): array
    {
        $atipica = $promedio && $promedio > 0
            && ($consumo > $promedio * 2.0 || $consumo < $promedio * 0.3);

        return [
            'es_atipica' => $atipica,
            'puntaje'    => null,
            'esperado'   => $promedio ? round($promedio, 2) : null,
            'motivo'     => $atipica ? 'Consumo fuera del rango del promedio histórico (regla de respaldo: IA no disponible).' : null,
            'modelo'     => 'regla-promedio',
        ];
    }
}

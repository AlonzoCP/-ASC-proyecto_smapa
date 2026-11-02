# ai-service: detección de consumos atípicos con IA

Componente de inteligencia artificial de SMAPA (pauta 4.9). Cada vez que un operador registra una lectura de un medidor de agua, el microservicio `lecturas` consulta a este servicio si el consumo es **normal**, **alto** (posible fuga o error de digitación) o **bajo** (posible medidor detenido o vivienda desocupada). Si es atípica, la lectura queda "Pendiente Revisión" y el operador ve la explicación en pantalla.

## Problema que resuelve

Las bases de la licitación piden detectar consumos atípicos (RU 20). La versión anterior usaba una regla fija: atípico si supera el doble del promedio histórico o baja del 30 %. Esa regla falla en dos casos frecuentes:

| Caso | Regla fija | IA |
| --- | --- | --- |
| En verano el consumo sube por riego (historial de invierno) | Lo marca como atípico: falsa alarma | Normal: considera la estación |
| Medidor nuevo, sin historial, con una fuga | No lo detecta: no hay promedio | Alto: lo compara con el consumo típico de la comuna |

Menos falsas alarmas significa menos visitas a terreno innecesarias. Detectar fugas en medidores nuevos evita pérdidas de agua y reclamos por boletas altas.

## Cómo funciona

1. **Línea base del medidor:** mediana de su historial (hasta 12 lecturas), sin el efecto de la estación, llevada al mes actual con un factor estacional (verano ×1,3, invierno ×0,8). Si no hay historial, usa el consumo típico de la comuna (17 m³/mes).
2. **Dos variables:** cuántas veces es el consumo respecto de lo esperado (escala logarítmica) y cuánto se aleja de la variación habitual de ese medidor.
3. **Isolation Forest** (scikit-learn, 300 árboles): algoritmo **no supervisado** que aprende cómo se ve un consumo normal y aísla los valores raros. No necesita ejemplos de fugas etiquetados, que la empresa no tiene.
4. **Explicación:** devuelve el consumo esperado, el rango normal de ese mes, un puntaje de 0 a 1 y un motivo en lenguaje simple.

El modelo se entrena **al construir la imagen**, con 4.000 hogares sintéticos de consumo normal (nivel log-normal en torno a 17 m³, estacionalidad y ruido mensual del 15 %). La semilla es fija, así que dos construcciones producen el mismo modelo. Una prueba de humo detiene la construcción si el modelo no distingue los casos obvios.

## API (interna, sin puertos publicados)

| Método y ruta | Uso |
| --- | --- |
| `POST /v1/consumo/evaluar` | `{"consumo": 48, "mes": 11, "historial": [{"consumo": 15, "mes": 10}, ...]}` |
| `GET /v1/modelo` | Versión, algoritmo y factores estacionales |
| `GET /health` | Healthcheck de Docker |
| `GET /metrics` | Métricas para Prometheus: evaluaciones por resultado y latencia |

## Continuidad

`lecturas` espera la respuesta como máximo 2 s (`IA_TIMEOUT_SEGUNDOS`). Si la IA no responde, aplica la regla anterior y guarda `ia_modelo = "regla-promedio"`. **Registrar una lectura nunca depende de la IA.** Prometheus avisa con la alerta `IANoDisponible` (warning).

## Demostración

```powershell
.\scripts\demo\probar-ia.ps1            # casos comparados con la regla anterior
.\scripts\demo\probar-ia.ps1 -Respaldo  # además, detiene la IA y muestra la continuidad
```

## Limitaciones y mejoras futuras

- El modelo aprende de datos sintéticos calibrados a un consumo típico, porque la base de demostración tiene pocas lecturas por medidor. Con datos reales de SMAPA, se reentrena con el mismo código (`app/entrenar.py`).
- Se podrían agregar variables como el tipo de inmueble o la temperatura del mes.

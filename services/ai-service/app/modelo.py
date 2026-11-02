"""
SMAPA - Detección de consumos atípicos con IA (Isolation Forest)

Idea: en vez de una regla fija ("más del doble del promedio"), el modelo
aprende cómo se ve un consumo NORMAL considerando:
  - la estación del año (en verano se riega y se consume más agua);
  - el historial propio del medidor (cada hogar tiene su nivel);
  - qué tan confiable es ese historial (pocas lecturas = más tolerancia).

Isolation Forest es un algoritmo de aprendizaje no supervisado: no necesita
ejemplos etiquetados de fugas. Aísla los puntos "raros" con cortes al azar;
los que quedan aislados con pocos cortes son anomalías.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np
from sklearn.ensemble import IsolationForest

VERSION_MODELO = "isolation-forest-1.0"

# Factor estacional del consumo de agua en la Región Metropolitana
# (verano: riego y piscinas; invierno: menor consumo). Promedio = 1.
_FACTORES = [1.30, 1.28, 1.14, 1.00, 0.90, 0.84, 0.82, 0.84, 0.90, 1.00, 1.10, 1.24]
_MEDIA = sum(_FACTORES) / 12
FACTOR_ESTACIONAL = [f / _MEDIA for f in _FACTORES]

MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
         "agosto", "septiembre", "octubre", "noviembre", "diciembre"]

# Consumo típico de un hogar de la comuna (m3/mes), para medidores sin historial
CONSUMO_TIPICO_COMUNA = 17.0


@dataclass
class Linea:
    """Nivel esperado de consumo de un medidor para un mes dado."""
    esperado: float        # m3 esperados ese mes
    dispersion: float      # variación normal (m3) ese mes
    base: str              # de dónde salió la estimación (para explicarla)


def linea_base(historial: list[tuple[float, int]], mes: int) -> Linea:
    """Estima el consumo esperado: mediana del historial sin estacionalidad,
    llevada al mes actual. La dispersión usa la MAD (robusta a valores raros)."""
    validos = [(c, m) for c, m in historial if c is not None and c >= 0 and 1 <= m <= 12]
    ajustados = np.array([c / FACTOR_ESTACIONAL[m - 1] for c, m in validos], dtype=float)
    f = FACTOR_ESTACIONAL[mes - 1]

    if len(ajustados) >= 3:
        base = float(np.median(ajustados))
        mad = float(np.median(np.abs(ajustados - base))) * 1.4826
        disp = max(mad, 0.15 * base, 1.0)
        origen = f"historial de {len(ajustados)} lecturas del medidor"
    elif len(ajustados) > 0:
        base = float(np.median(ajustados))
        disp = max(0.35 * base, 2.0)
        origen = f"historial corto ({len(ajustados)} lectura{'s' if len(ajustados) > 1 else ''})"
    else:
        base = CONSUMO_TIPICO_COMUNA
        disp = 0.5 * base
        origen = "consumo típico de la comuna (medidor sin historial)"

    return Linea(esperado=base * f, dispersion=disp * f, base=origen)


def caracteristicas(consumo: float, linea: Linea) -> list[float]:
    """Las dos variables que mira el modelo:
       1. razón logarítmica entre el consumo y lo esperado (detecta "veces más");
       2. desviación en unidades de dispersión (detecta "fuera de lo habitual
          para ESTE medidor"), acotada para que un valor extremo no domine."""
    razon = math.log((consumo + 1.0) / (linea.esperado + 1.0))
    z = (consumo - linea.esperado) / linea.dispersion
    return [razon, max(-10.0, min(10.0, z))]


def datos_entrenamiento(n_hogares: int = 4000, semilla: int = 42) -> np.ndarray:
    """Hogares sintéticos con consumo NORMAL (sin fugas): nivel propio
    log-normal en torno a 17 m3, estacionalidad, ruido mensual del 15 % e
    historiales de 0 a 12 lecturas. El modelo aprende la forma de lo normal."""
    rng = np.random.default_rng(semilla)
    filas = []
    for _ in range(n_hogares):
        nivel = rng.lognormal(mean=math.log(CONSUMO_TIPICO_COMUNA), sigma=0.45)
        largo = int(rng.integers(0, 13))
        mes_actual = int(rng.integers(1, 13))
        historial = []
        for k in range(largo, 0, -1):
            m = (mes_actual - k - 1) % 12 + 1
            historial.append((nivel * FACTOR_ESTACIONAL[m - 1] * rng.lognormal(0, 0.15), m))
        actual = nivel * FACTOR_ESTACIONAL[mes_actual - 1] * rng.lognormal(0, 0.15)
        filas.append(caracteristicas(actual, linea_base(historial, mes_actual)))
    return np.array(filas)


def entrenar(semilla: int = 42) -> IsolationForest:
    modelo = IsolationForest(n_estimators=300, contamination=0.02, random_state=semilla)
    modelo.fit(datos_entrenamiento(semilla=semilla))
    return modelo


def evaluar(modelo: IsolationForest, consumo: float, mes: int,
            historial: list[tuple[float, int]]) -> dict:
    """Evalúa un consumo y explica el resultado en lenguaje simple."""
    linea = linea_base(historial, mes)
    x = np.array([caracteristicas(consumo, linea)])
    decision = float(modelo.decision_function(x)[0])      # < 0 = anomalía
    es_atipica = decision < 0
    # Puntaje 0-1 (0,5 = en el límite): más alto, más atípico
    puntaje = 1.0 / (1.0 + math.exp(decision * 25.0))

    # Rango normal: los consumos que el modelo aceptaría este mes
    candidatos = np.linspace(0, max(linea.esperado * 4, consumo * 1.2, 10), 400)
    xs = np.array([caracteristicas(float(c), linea) for c in candidatos])
    normales = candidatos[modelo.decision_function(xs) >= 0]
    rango = (float(normales.min()), float(normales.max())) if len(normales) else (None, None)

    nombre_mes = MESES[mes - 1]
    esperado = round(linea.esperado, 1)
    if not es_atipica:
        tipo = "normal"
        motivo = f"Consumo dentro de lo esperado para {nombre_mes} ({esperado} m³)."
    elif consumo > linea.esperado:
        tipo = "alto"
        veces = consumo / linea.esperado if linea.esperado > 0 else float("inf")
        motivo = (f"Consumo {veces:.1f} veces el esperado para {nombre_mes} ({esperado} m³). "
                  "Posible fuga o error de digitación.")
    else:
        tipo = "bajo"
        motivo = (f"Consumo muy inferior al esperado para {nombre_mes} ({esperado} m³). "
                  "Posible medidor detenido o vivienda desocupada.")

    return {
        "es_atipica": es_atipica,
        "tipo": tipo,
        "puntaje": round(puntaje, 3),
        "consumo": round(consumo, 2),
        "consumo_esperado": esperado,
        "rango_normal": [round(rango[0], 1) if rango[0] is not None else None,
                         round(rango[1], 1) if rango[1] is not None else None],
        "base_estimacion": linea.base,
        "motivo": motivo,
        "modelo": VERSION_MODELO,
    }


def regla_anterior(consumo: float, historial: list[tuple[float, int]]) -> bool:
    """Regla original de SMAPA (RU 20): atípico si supera el doble del promedio
    o baja del 30 %. Se usa solo para comparar en la demostración."""
    previos = [c for c, _ in historial]
    if not previos:
        return False
    promedio = sum(previos) / len(previos)
    return promedio > 0 and (consumo > promedio * 2 or consumo < promedio * 0.3)

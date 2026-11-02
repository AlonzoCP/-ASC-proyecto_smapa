"""
SMAPA - Servicio de IA (ai-service)

API interna (red backend-net, sin puertos publicados). La llama el
microservicio "lecturas" cada vez que se registra una lectura.

  POST /v1/consumo/evaluar   evalúa un consumo (lo usa lecturas)
  GET  /v1/modelo            versión y datos del modelo cargado
  GET  /health               estado (healthcheck de Docker)
  GET  /metrics              métricas para Prometheus
"""
from __future__ import annotations

import time
from pathlib import Path

import joblib
from fastapi import FastAPI, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Gauge, Histogram, generate_latest
from pydantic import BaseModel, Field

from app import modelo as M

RUTA_MODELO = Path(__file__).resolve().parent.parent / "modelo" / "modelo.joblib"

# El modelo se entrena al construir la imagen (Dockerfile); si faltara, se entrena aquí
_modelo = joblib.load(RUTA_MODELO) if RUTA_MODELO.exists() else M.entrenar()

app = FastAPI(title="SMAPA ai-service", version="1.0",
              description="Detección de consumos atípicos de agua con Isolation Forest")

EVALUACIONES = Counter("smapa_ia_evaluaciones_total", "Consumos evaluados por la IA", ["resultado"])
LATENCIA = Histogram("smapa_ia_latencia_segundos", "Tiempo de cada evaluación",
                     buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0))
INFO = Gauge("smapa_ia_modelo_info", "Modelo cargado (valor siempre 1)", ["version"])
INFO.labels(version=M.VERSION_MODELO).set(1)


class LecturaPrevia(BaseModel):
    consumo: float = Field(ge=0, description="Consumo de ese mes en m³")
    mes: int = Field(ge=1, le=12, description="Mes de la lectura (1-12)")


class Solicitud(BaseModel):
    consumo: float = Field(ge=0, description="Consumo del mes actual en m³")
    mes: int = Field(ge=1, le=12, description="Mes de la lectura actual (1-12)")
    historial: list[LecturaPrevia] = Field(default_factory=list, max_length=36)
    medidor_id: int | None = None


@app.post("/v1/consumo/evaluar")
def evaluar(s: Solicitud) -> dict:
    inicio = time.perf_counter()
    r = M.evaluar(_modelo, s.consumo, s.mes, [(h.consumo, h.mes) for h in s.historial])
    LATENCIA.observe(time.perf_counter() - inicio)
    EVALUACIONES.labels(resultado=r["tipo"]).inc()
    return r


@app.get("/v1/modelo")
def info_modelo() -> dict:
    return {
        "modelo": M.VERSION_MODELO,
        "algoritmo": "Isolation Forest (scikit-learn), aprendizaje no supervisado",
        "arboles": _modelo.n_estimators,
        "variables": ["razón logarítmica consumo/esperado", "desviación respecto del historial del medidor"],
        "estacionalidad": {m: round(f, 2) for m, f in zip(M.MESES, M.FACTOR_ESTACIONAL)},
        "consumo_tipico_comuna_m3": M.CONSUMO_TIPICO_COMUNA,
    }


@app.get("/health")
def salud() -> dict:
    return {"status": "ok", "modelo": M.VERSION_MODELO}


@app.get("/metrics")
def metricas() -> Response:
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)

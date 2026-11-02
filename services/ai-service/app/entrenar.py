"""Entrena el modelo y lo guarda (se ejecuta al construir la imagen).

Semilla fija: dos construcciones producen exactamente el mismo modelo.
"""
from pathlib import Path

import joblib

from app import modelo as M

destino = Path(__file__).resolve().parent.parent / "modelo" / "modelo.joblib"
destino.parent.mkdir(parents=True, exist_ok=True)
joblib.dump(M.entrenar(), destino)

# Prueba de humo: si el modelo no distingue lo obvio, la construcción falla
m = joblib.load(destino)
historial = [(15.0, m_) for m_ in range(3, 11)]
assert not M.evaluar(m, 16.0, 11, historial)["es_atipica"], "un consumo normal salió atípico"
assert M.evaluar(m, 60.0, 11, historial)["tipo"] == "alto", "no detectó un consumo muy alto"
assert M.evaluar(m, 0.5, 11, historial)["tipo"] == "bajo", "no detectó un consumo casi nulo"
print(f"Modelo {M.VERSION_MODELO} entrenado y verificado: {destino}")

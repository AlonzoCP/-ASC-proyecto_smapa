# =============================================================
# SMAPA - Servicio de IA: detección de consumos atípicos
# Python 3.12 + FastAPI + scikit-learn (Isolation Forest)
# =============================================================
FROM python:3.12.8-slim-bookworm

# Unidad 3 (Parte B, Trivy): parches de seguridad del sistema base al construir
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

LABEL maintainer="Equipo SMAPA <contacto@smapa.local>" \
      description="IA de SMAPA: detecta consumos de agua atípicos (posibles fugas o medidores detenidos)" \
      version="1.0"

# Sin archivos .pyc ni salida en búfer (los registros salen al instante)
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /srv

# 1. Dependencias primero: esta capa se reutiliza mientras requirements.txt no cambie
COPY requirements.txt .
RUN pip install -r requirements.txt

# 2. Código y entrenamiento del modelo DURANTE la construcción: la imagen ya
#    trae el modelo listo (arranque inmediato) y, con semilla fija, siempre
#    es el mismo. Si la prueba de humo falla, la construcción se detiene.
COPY app ./app
RUN python -m app.entrenar

# 3. Usuario sin privilegios
RUN useradd --system --uid 10001 --no-create-home ia
USER ia

EXPOSE 8000

HEALTHCHECK --interval=15s --timeout=5s --start-period=20s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)"

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]

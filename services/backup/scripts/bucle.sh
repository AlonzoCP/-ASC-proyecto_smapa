#!/bin/bash
# =============================================================
# SMAPA - Proceso principal del contenedor de respaldos
# Reemplaza al cron de vm-lb: un ciclo al iniciar y luego uno cada hora.
# Un contenedor ejecuta un solo proceso; este bucle es ese proceso.
# =============================================================
source /usr/local/lib/smapa/comun.sh
trap - ERR   # el bucle no debe terminar si un ciclo falla

INTERVALO="${INTERVALO_SEGUNDOS:-3600}"

log INICIO "contenedor de respaldos iniciado (ciclo cada ${INTERVALO} s)"

# Espera a que MySQL acepte conexiones del usuario backup (máximo 5 minutos)
for _ in $(seq 1 60); do
    mysqladmin "${CONEXION[@]}" ping --silent 2>/dev/null && break
    sleep 5
done

while true; do
    if respaldo.sh; then
        :
    else
        log ERROR "el ciclo de respaldo falló; se reintenta en ${INTERVALO} s"
    fi
    sleep "$INTERVALO"
done

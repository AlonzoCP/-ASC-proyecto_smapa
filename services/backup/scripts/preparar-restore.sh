#!/bin/bash
# =============================================================
# SMAPA - Prepara un archivo de restauración hasta un momento dado
#
#   preparar-restore.sh ["AAAA-MM-DD HH:MM:SS"]   (hora de Chile)
#
# Toma el último respaldo completo anterior a ese momento y le suma los
# cambios de los binlogs hasta ese segundo. El resultado es UN archivo:
# borra la base, la recrea desde el completo y aplica los cambios.
# No modifica la base: eso lo hace scripts/restore/restaurar.ps1.
# =============================================================
source /usr/local/lib/smapa/comun.sh

hasta="${1:-$(date '+%Y-%m-%d %H:%M:%S')}"
if ! date -d "$hasta" >/dev/null 2>&1; then
    echo "Fecha no válida: '$hasta'. Formato: AAAA-MM-DD HH:MM:SS" >&2; exit 2
fi
hasta=$(date -d "$hasta" '+%Y-%m-%d %H:%M:%S')
marca_hasta=$(date -d "$hasta" +%Y%m%d-%H%M%S)

# Primero, copia los binlogs más recientes: así se puede llegar hasta el último segundo
respaldo-incremental.sh >/dev/null
bloquear

# 1. Último respaldo completo tomado ANTES del momento pedido
completo=""
for f in $(ls "$DIR"/completos/completo-*.sql.gz 2>/dev/null | sort); do
    m=$(basename "$f" .sql.gz); m=${m#completo-}
    [[ "$m" < "$marca_hasta" || "$m" == "$marca_hasta" ]] && completo="$f"
done
if [ -z "$completo" ]; then
    echo "No hay un respaldo completo anterior a $hasta" >&2; exit 3
fi

# 2. Integridad: el checksum de cada archivo debe coincidir
( cd "$DIR/completos" && sha256sum -c --quiet "${completo##*/}.sha256" )

# 3. Binlog y posición en que se tomó el completo (anotados por --source-data=2)
# (se leen solo las primeras líneas; "|| true" porque al cortar la lectura
#  gunzip recibe SIGPIPE y, con pipefail, eso no debe contar como error)
linea=$( { gunzip -c "$completo" 2>/dev/null || true; } | head -n 80 \
         | grep -m1 -E "CHANGE (MASTER|REPLICATION SOURCE) TO" || true)
if [ -z "$linea" ]; then
    echo "El respaldo ${completo##*/} no indica su posición en el binlog" >&2; exit 5
fi
binlog_inicio=$(sed -E "s/.*_LOG_FILE='([^']+)'.*/\1/" <<< "$linea")
posicion=$(sed -E "s/.*_LOG_POS=([0-9]+).*/\1/" <<< "$linea")

# 4. Binlogs desde ese punto en adelante, verificados
archivos=()
for b in $(ls "$DIR"/binlogs/mysql-bin.[0-9]* 2>/dev/null | grep -v '\.sha256$' | sort); do
    n=${b##*/}
    [[ "$n" < "$binlog_inicio" ]] && continue
    ( cd "$DIR/binlogs" && sha256sum -c --quiet "$n.sha256" )
    archivos+=("$b")
done
if [ "${#archivos[@]}" -eq 0 ] || [ "${archivos[0]##*/}" != "$binlog_inicio" ]; then
    echo "Falta la copia de $binlog_inicio: no se puede continuar desde el respaldo completo" >&2; exit 4
fi

# 5. Archivo de restauración
salida="$DIR/restore/restore-$marca_hasta.sql.gz"
{
    echo "-- SMAPA: restauración hasta $hasta"
    echo "-- Completo: ${completo##*/} | binlogs: ${archivos[*]##*/}"
    # Las tablas creadas después del completo harían fallar la reaplicación
    echo "DROP DATABASE IF EXISTS \`$BD\`;"
    gunzip -c "$completo"
    # --skip-gtids    : los cambios se aplican como transacciones nuevas
    # --database      : solo los cambios de la base smapa (no usuarios de MySQL)
    # --stop-datetime : se detiene justo antes del incidente
    mysqlbinlog --skip-gtids --database="$BD" --start-position="$posicion" \
        --stop-datetime="$hasta" "${archivos[@]}"
} | gzip > "$salida.parcial"
mv "$salida.parcial" "$salida"
( cd "$DIR/restore" && sha256sum "${salida##*/}" > "${salida##*/}.sha256" )

log RESTORE "preparado ${salida##*/}: ${completo##*/} + ${#archivos[@]} binlog(s) hasta $hasta"
echo "COMPLETO=${completo##*/}"
echo "BINLOGS=${#archivos[@]}"
echo "HASTA=$hasta"
echo "ARCHIVO=${salida##*/}"

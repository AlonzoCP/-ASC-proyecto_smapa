#!/bin/bash
# =============================================================
# SMAPA - Respaldo completo de la base de datos
# Foto consistente de toda la base, comprimida y con checksum.
# =============================================================
source /usr/local/lib/smapa/comun.sh
bloquear

marca=$(date +%Y%m%d-%H%M%S)
archivo="$DIR/completos/completo-$marca.sql.gz"

# --single-transaction : foto consistente sin bloquear a la aplicación
# --source-data=2      : anota en el respaldo el binlog y la posición en que se
#                        tomó (desde ahí se aplican los incrementales)
# --flush-logs         : abre un binlog nuevo justo en ese punto
# --set-gtid-purged=OFF: permite restaurar sobre el mismo servidor (con GTID activo)
# --databases          : incluye CREATE DATABASE, para restaurar aunque se haya borrado
mysqldump "${CONEXION[@]}" \
    --single-transaction --source-data=2 --flush-logs --set-gtid-purged=OFF \
    --routines --triggers --events --databases "$BD" | gzip > "$archivo.parcial"

# Un volcado que se cortó no termina con "Dump completed": se descarta
if ! gunzip -c "$archivo.parcial" | tail -n 1 | grep -q "Dump completed"; then
    rm -f "$archivo.parcial"
    log ERROR "respaldo completo incompleto: no termina con 'Dump completed'"
    exit 1
fi
mv "$archivo.parcial" "$archivo"
( cd "$DIR/completos" && sha256sum "${archivo##*/}" > "${archivo##*/}.sha256" )
chmod 600 "$archivo" "$archivo.sha256"

copiar_externo "$archivo" completos
copiar_externo "$archivo.sha256" completos

log COMPLETO "OK ${archivo##*/} ($(du -h "$archivo" | cut -f1))"

#!/bin/bash
# =============================================================
# SMAPA - Respaldo incremental: copia de los binlogs
# El binlog es el registro que MySQL lleva de cada cambio, en orden.
# Se cierra el binlog actual y se copian los que aún no tienen copia.
# =============================================================
source /usr/local/lib/smapa/comun.sh
bloquear

# Cierra el binlog en uso: así todos los cambios hasta ahora quedan en
# archivos cerrados, que ya no cambian y se pueden copiar completos.
mysql "${CONEXION[@]}" -e "FLUSH BINARY LOGS"

mapfile -t binlogs < <(mysql "${CONEXION[@]}" -N -e "SHOW BINARY LOGS" | awk '{print $1}')
activo="${binlogs[-1]}"   # el recién abierto: se copiará en la próxima ejecución

copiados=0
for b in "${binlogs[@]}"; do
    [ "$b" = "$activo" ] && continue
    [ -f "$DIR/binlogs/$b" ] && continue
    # Lee el binlog desde el servidor, por la red, tal como está (--raw)
    mysqlbinlog "${CONEXION[@]}" --read-from-remote-server --raw \
        --result-file="$DIR/binlogs/" "$b"
    ( cd "$DIR/binlogs" && sha256sum "$b" > "$b.sha256" )
    chmod 600 "$DIR/binlogs/$b" "$DIR/binlogs/$b.sha256"
    copiar_externo "$DIR/binlogs/$b" binlogs
    copiar_externo "$DIR/binlogs/$b.sha256" binlogs
    copiados=$((copiados + 1))
done

log INCREMENTAL "OK $copiados binlog(s) nuevos; el siguiente será $activo"

#!/bin/bash
# =============================================================
# SMAPA - Ciclo de respaldo (lo ejecuta el bucle cada hora)
#   1. Si no hay un respaldo completo de los últimos 7 días, lo genera.
#      (El equipo no está encendido de noche: una hora fija podría no
#      llegar nunca. Igual que en la Unidad 1.)
#   2. Copia los binlogs nuevos (incremental).
#   3. Borra lo que superó su retención.
# =============================================================
source /usr/local/lib/smapa/comun.sh

if ! find "$DIR/completos" -name 'completo-*.sql.gz' -mtime -7 | grep -q .; then
    respaldo-completo.sh
fi
respaldo-incremental.sh

# Retención: 28 días los completos y 35 los binlogs (más que el ciclo entre
# dos completos, para poder restaurar desde cualquiera de los guardados)
find "$DIR/completos" -name 'completo-*' -mtime +"$RETENCION_COMPLETOS" -delete
find "$DIR/binlogs" -name 'mysql-bin.*' -mtime +"$RETENCION_BINLOGS" -delete
if [ -d "$EXTERNO" ]; then
    find "$EXTERNO/completos" -name 'completo-*' -mtime +"$RETENCION_COMPLETOS" -delete 2>/dev/null || true
    find "$EXTERNO/binlogs" -name 'mysql-bin.*' -mtime +"$RETENCION_BINLOGS" -delete 2>/dev/null || true
fi

# Marca de último ciclo correcto: la usa el HEALTHCHECK del contenedor
touch "$DIR/.ultimo_ok"

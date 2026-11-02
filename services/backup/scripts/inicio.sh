#!/bin/bash
# =============================================================
# SMAPA - Arranque del contenedor de respaldos
#
# Corre como root SOLO para dejar las carpetas de respaldo a nombre del
# usuario "mysql" (el volumen lo crea Docker a nombre de root la primera
# vez) y luego cede los privilegios: el ciclo de respaldos corre como
# "mysql", sin privilegios. gosu viene incluido en la imagen de MySQL.
# =============================================================
set -e
for d in "${DIR_RESPALDOS:-/respaldos}" "${DIR_EXTERNO:-/respaldos-externo}"; do
    mkdir -p "$d"
    # En una carpeta de Windows el cambio de dueño puede no aplicar: no es error
    chown mysql:mysql "$d" 2>/dev/null || true
done
exec gosu mysql bucle.sh

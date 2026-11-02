#!/bin/bash
# =============================================================
# SMAPA - Configuración común de los scripts de respaldo
# Todos los valores vienen de variables de entorno (docker-compose.yml).
# =============================================================
set -euo pipefail

# Si se ejecuta como root (por ejemplo, "docker compose exec backup ..."),
# se vuelve a lanzar como "mysql": así todos los archivos quedan con el
# mismo dueño y el ciclo automático siempre puede escribirlos
if [ "$(id -u)" = "0" ] && command -v gosu >/dev/null; then
    exec gosu mysql "$0" "$@"
fi

DIR="${DIR_RESPALDOS:-/respaldos}"             # 1.ª ubicación: volumen de Docker
EXTERNO="${DIR_EXTERNO:-/respaldos-externo}"   # 2.ª ubicación: carpeta de Windows
BD="${MYSQL_DATABASE:-smapa}"
RETENCION_COMPLETOS="${RETENCION_COMPLETOS_DIAS:-28}"
RETENCION_BINLOGS="${RETENCION_BINLOGS_DIAS:-35}"

# Usuario "backup" de MySQL: solo lectura más lo necesario para leer binlogs.
# MYSQL_PWD evita poner la contraseña en la línea de comandos (no aparece en "ps").
export MYSQL_PWD="${MYSQL_BACKUP_PASSWORD:?Falta MYSQL_BACKUP_PASSWORD}"
CONEXION=(--host="${MYSQL_HOST:-mysql}" --port="${MYSQL_PORT:-3306}" --user="${MYSQL_BACKUP_USER:-backup}")

mkdir -p "$DIR/completos" "$DIR/binlogs" "$DIR/restore"
chmod 700 "$DIR/completos" "$DIR/binlogs" "$DIR/restore" 2>/dev/null || true

# Registro: cada línea con fecha, tipo y resultado (igual que backup.log de la Unidad 1)
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" | tee -a "$DIR/respaldos.log"
}

# Copia un archivo a la segunda ubicación, si está montada
copiar_externo() {
    local origen="$1" subdir="$2"
    if [ -d "$EXTERNO" ]; then
        mkdir -p "$EXTERNO/$subdir"
        # Sin "cp -p": en una carpeta de Windows no se puede cambiar el dueño
        # y cp fallaría. Solo se conserva la fecha (la usa la retención).
        cp "$origen" "$EXTERNO/$subdir/"
        touch -r "$origen" "$EXTERNO/$subdir/${origen##*/}" 2>/dev/null || true
    fi
}

# Evita que dos operaciones se ejecuten a la vez (por ejemplo, el ciclo
# automático y un respaldo lanzado a mano): la segunda espera a la primera
bloquear() {
    exec 9>"$DIR/.bloqueo"
    flock 9
}

# Si un script falla, el registro indica en qué línea
trap 'log ERROR "falló ${BASH_SOURCE[0]##*/} en la línea $LINENO"' ERR

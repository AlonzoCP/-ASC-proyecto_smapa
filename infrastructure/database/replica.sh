#!/bin/sh
# =============================================================
# SMAPA - Configura la réplica de MySQL (equivale a vm-db2)
#
# Se ejecuta DENTRO del contenedor mysql-replica (lo llama deploy.ps1).
# Es idempotente: si la réplica ya replica bien, no cambia nada.
#
#   1. Si nunca se configuró: copia toda la base desde el primario con
#      mysqldump (incluidos los usuarios) y la posición GTID exacta.
#   2. Configura la replicación con GTID (SOURCE_AUTO_POSITION=1) y
#      conexión cifrada (SOURCE_SSL=1) con el usuario "replicador".
#   3. Deja la réplica en solo lectura (super_read_only), también tras
#      reiniciarse (SET PERSIST).
#
# Las contraseñas vienen de las variables del contenedor: no pasan por la
# línea de comandos de Windows ni quedan en el historial.
# =============================================================
set -eu

ORIGEN="${REPLICA_ORIGEN:-mysql}"
PUERTO="${REPLICA_ORIGEN_PUERTO:-3306}"
: "${MYSQL_ROOT_PASSWORD:?Falta MYSQL_ROOT_PASSWORD}"
: "${MYSQL_REPLICATION_PASSWORD:?Falta MYSQL_REPLICATION_PASSWORD}"
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"

local_sql() { mysql -uroot -N -B -e "$1"; }
estado() {   # valor de un campo de SHOW REPLICA STATUS (vacío si no hay replicación)
    mysql -uroot -e "SHOW REPLICA STATUS\G" | sed -n "s/^ *$1: //p"
}

io=$(estado Replica_IO_Running); sqlr=$(estado Replica_SQL_Running)
if [ "$io" = "Yes" ] && [ "$sqlr" = "Yes" ]; then
    echo "Réplica ya configurada y replicando (atraso: $(estado Seconds_Behind_Source) s)"
    exit 0
fi

if [ -n "$(estado Source_Host)" ]; then
    # Configurada pero detenida (por ejemplo, tras un reinicio): reanudar
    echo "Réplica configurada pero detenida: se reanuda"
    local_sql "START REPLICA;" || true
    sleep 5
    if [ "$(estado Replica_IO_Running)" = "Yes" ] && [ "$(estado Replica_SQL_Running)" = "Yes" ]; then
        echo "Réplica reanudada"; exit 0
    fi
    echo "No se pudo reanudar ($(estado Last_IO_Error)$(estado Last_SQL_Error)); se copia de nuevo desde el primario"
fi

echo "Copiando la base completa desde $ORIGEN (copia inicial)..."
# Deja la réplica vacía y escribible solo durante la copia
local_sql "STOP REPLICA; RESET REPLICA ALL; SET GLOBAL super_read_only = OFF; SET GLOBAL read_only = OFF; RESET MASTER;"

# --all-databases     : datos y usuarios (tabla mysql.user), así la réplica
#                       tiene los mismos usuarios que el primario
# --single-transaction: foto consistente sin bloquear a la aplicación
# --set-gtid-purged=ON: anota qué transacciones ya incluye la copia; la
#                       replicación sigue exactamente desde ahí
mysqldump -h "$ORIGEN" -P "$PUERTO" -uroot --all-databases --single-transaction \
    --set-gtid-purged=ON --routines --events --triggers --default-character-set=utf8mb4 \
  | mysql -uroot --default-character-set=utf8mb4

# Aplica los usuarios copiados. NO_WRITE_TO_BINLOG: la réplica no debe tener
# transacciones propias (GTID "errantes"), o una promoción posterior fallaría
local_sql "FLUSH NO_WRITE_TO_BINLOG PRIVILEGES;"

local_sql "CHANGE REPLICATION SOURCE TO
    SOURCE_HOST='$ORIGEN', SOURCE_PORT=$PUERTO,
    SOURCE_USER='replicador', SOURCE_PASSWORD='$MYSQL_REPLICATION_PASSWORD',
    SOURCE_AUTO_POSITION=1, SOURCE_SSL=1, SOURCE_CONNECT_RETRY=10;
  START REPLICA;
  SET PERSIST read_only = ON;
  SET PERSIST super_read_only = ON;"

# Espera hasta 30 s a que los dos hilos de replicación estén activos
for _ in $(seq 1 15); do
    if [ "$(estado Replica_IO_Running)" = "Yes" ] && [ "$(estado Replica_SQL_Running)" = "Yes" ]; then
        echo "Réplica configurada: replicando desde $ORIGEN con GTID, solo lectura"
        exit 0
    fi
    sleep 2
done
echo "La réplica no quedó replicando: $(estado Last_IO_Error) $(estado Last_SQL_Error)" >&2
exit 1

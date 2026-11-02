#!/bin/sh
# =============================================================
# SMAPA - Operaciones de failover de MySQL (primario <-> réplica)
#
# Se ejecuta DENTRO de un contenedor MySQL; lo llaman los scripts de
# scripts/failover/. Todo el SQL está aquí para no depender de las
# comillas de PowerShell.
#
#   failover.sh estado            rol, replicación y GTID de este servidor
#   failover.sh promover          la réplica pasa a primario (escribible)
#   failover.sh alcanzar HOST     este servidor (el primario antiguo) copia
#                                 desde HOST lo que le falta y vuelve a ser
#                                 primario escribible
#   failover.sh replicar HOST     este servidor vuelve a ser réplica de HOST
#                                 (solo lectura)
#
# Con GTID cada transacción tiene un identificador único: por eso un
# servidor sabe exactamente qué le falta y se pone al día solo
# (SOURCE_AUTO_POSITION=1), sin copiar la base completa.
# =============================================================
set -eu
: "${MYSQL_ROOT_PASSWORD:?Falta MYSQL_ROOT_PASSWORD}"
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
PUERTO="${MYSQL_PUERTO_REMOTO:-3306}"

sql()    { mysql -uroot -N -B -r -e "$1"; }
remoto() { mysql -uroot -N -B -r -h "$1" -P "$PUERTO" -e "$2"; }
campo()  { mysql -uroot -e "SHOW REPLICA STATUS\G" | sed -n "s/^ *$1: //p"; }
gtid()   { sql "SELECT @@GLOBAL.gtid_executed" | tr -d '\n '; }

origen_replicacion() {   # $1 = host del que se copian los cambios
    : "${MYSQL_REPLICATION_PASSWORD:?Falta MYSQL_REPLICATION_PASSWORD}"
    sql "STOP REPLICA; RESET REPLICA ALL;
         CHANGE REPLICATION SOURCE TO SOURCE_HOST='$1', SOURCE_PORT=$PUERTO,
           SOURCE_USER='replicador', SOURCE_PASSWORD='$MYSQL_REPLICATION_PASSWORD',
           SOURCE_AUTO_POSITION=1, SOURCE_SSL=1, SOURCE_CONNECT_RETRY=10;
         START REPLICA;"
}

case "${1:-estado}" in
estado)
    ro=$(sql "SELECT @@GLOBAL.super_read_only")
    if [ "$ro" = "1" ]; then echo "ROL=replica"; else echo "ROL=primario"; fi
    echo "ORIGEN=$(campo Source_Host)"
    echo "IO=$(campo Replica_IO_Running)"
    echo "SQL=$(campo Replica_SQL_Running)"
    echo "ATRASO=$(campo Seconds_Behind_Source)"
    echo "GTID=$(gtid)"
    ;;

promover)
    # Deja de replicar y acepta escrituras. SET PERSIST: se mantiene aunque
    # el contenedor se reinicie durante la contingencia.
    sql "STOP REPLICA; RESET REPLICA ALL;
         SET PERSIST super_read_only = OFF;
         SET PERSIST read_only = OFF;"
    echo "Promovida a primario. GTID=$(gtid)"
    ;;

alcanzar)
    host="${2:?Falta el host}"
    local_set=$(gtid); remoto_set=$(remoto "$host" "SELECT @@GLOBAL.gtid_executed" | tr -d '\n ')
    # El primario antiguo no puede tener transacciones que la réplica nunca
    # recibió (se perderían o chocarían con las de la contingencia)
    ok=$(remoto "$host" "SELECT GTID_SUBSET('$local_set', '$remoto_set')")
    if [ "$ok" != "1" ]; then
        echo "El primario tiene transacciones que $host no recibió:" >&2
        sql "SELECT GTID_SUBTRACT('$local_set', '$remoto_set')" >&2
        echo "No se puede volver automáticamente: revisar a mano o restaurar desde respaldos." >&2
        exit 3
    fi
    # Mientras se pone al día, nadie más puede escribir en él
    sql "SET GLOBAL super_read_only = ON;"
    origen_replicacion "$host"
    echo "Copiando los cambios hechos durante la contingencia..."
    r=$(sql "SELECT WAIT_FOR_EXECUTED_GTID_SET('$remoto_set', 120)")
    if [ "$r" != "0" ]; then
        echo "No terminó de copiar los cambios en 120 s: $(campo Last_IO_Error) $(campo Last_SQL_Error)" >&2
        exit 4
    fi
    sql "STOP REPLICA; RESET REPLICA ALL;
         SET PERSIST super_read_only = OFF;
         SET PERSIST read_only = OFF;"
    echo "Primario al día y escribible. GTID=$(gtid)"
    ;;

replicar)
    host="${2:?Falta el host}"
    sql "SET PERSIST read_only = ON; SET PERSIST super_read_only = ON;"
    origen_replicacion "$host"
    for _ in $(seq 1 15); do
        if [ "$(campo Replica_IO_Running)" = "Yes" ] && [ "$(campo Replica_SQL_Running)" = "Yes" ]; then
            echo "Réplica de $host otra vez, en solo lectura"; exit 0
        fi
        sleep 2
    done
    echo "La réplica no quedó replicando: $(campo Last_IO_Error) $(campo Last_SQL_Error)" >&2
    exit 1
    ;;

*)
    echo "Uso: failover.sh estado | promover | alcanzar HOST | replicar HOST" >&2; exit 2 ;;
esac

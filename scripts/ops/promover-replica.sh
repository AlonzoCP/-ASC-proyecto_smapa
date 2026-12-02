#!/usr/bin/env bash
# =============================================================
# SMAPA - Promueve la réplica de MySQL a primario (EC2-Core)
#
# Equivale a scripts/failover/promover-replica.ps1 de la Unidad 2 (y a
# keepalived moviendo la IP virtual de vm-db1 a vm-db2 en la Unidad 1).
# El SQL está en infrastructure/database/failover.sh.
#   1. Comprueba que la réplica esté al día.
#   2. Detiene el primario si sigue encendido: nunca dos primarios.
#   3. Suspende los respaldos durante la contingencia.
#   4. La réplica deja de replicar y acepta escrituras.
#   5. Le asigna el nombre "mysql" en smapa-data-net: los microservicios,
#      el exporter y los respaldos se conectan a ella sin reiniciarse.
#   6. Comprueba la API a través del gateway de EC2-Edge.
#
# Uso (en EC2-Core):
#   docker compose -f compose.core.yml stop mysql   # simula la caída
#   ./scripts/ops/promover-replica.sh [--confirmado]
# Para volver: ./scripts/ops/volver-a-primario.sh
# =============================================================
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck source=scripts/ops/comun.sh
source scripts/ops/comun.sh
C=(docker compose -f compose.core.yml)
RED=smapa-data-net

REPLICA=$("${C[@]}" ps -q mysql-replica)
[ -n "$REPLICA" ] || fallar "el contenedor mysql-replica no está en ejecución."
replica_promovida && fallar "la réplica ya está promovida (contingencia activa)." "Para volver: ./scripts/ops/volver-a-primario.sh"

paso "1/5" "Estado de la réplica"
ESTADO=$(failover_sql mysql-replica estado)
campo() { sed -n "s/^$1=//p" <<< "$ESTADO"; }
[ "$(campo ROL)" = replica ] || fallar "mysql-replica no está en modo réplica." "Revise: docker compose -f compose.core.yml logs mysql-replica"
ATRASO=$(campo ATRASO)
if [ -n "$ATRASO" ] && [ "$ATRASO" != 0 ] && [ "$ATRASO" != NULL ]; then aviso "La réplica iba $ATRASO s atrasada: esos cambios podrían faltar."; fi
if [ "$(campo IO)" = Yes ]; then ok "Réplica en solo lectura y conectada al primario"
else ok "Réplica en solo lectura; sin conexión con el primario (esperable si cayó): $(campo IO)"; fi

PRIMARIO=$("${C[@]}" ps -q --status running mysql)
[ -n "$PRIMARIO" ] && aviso "El primario sigue encendido: se detendrá para que no haya dos primarios."

if [ "${1:-}" != "--confirmado" ]; then
  echo
  read -r -p "    Escriba PROMOVER para que la réplica pase a ser el primario: " R
  [ "$R" = PROMOVER ] || { aviso "Cancelado: no se modificó nada."; exit 0; }
fi

if [ -n "$PRIMARIO" ]; then
  paso "2/5" "Deteniendo el primario"
  "${C[@]}" stop mysql > /dev/null 2>&1
  ok "Primario detenido"
fi

paso "3/5" "Suspendiendo los respaldos durante la contingencia"
# Los binlogs de la réplica tienen otra numeración: mezclarlos con los del
# primario confundiría una restauración. Al volver se toma un completo nuevo.
"${C[@]}" stop backup > /dev/null 2>&1
ok "Contenedor backup detenido"

paso "4/5" "Promoviendo la réplica y moviéndole el nombre \"mysql\""
failover_sql mysql-replica promover || fallar "no se pudo promover la réplica (ver el mensaje de arriba)."
docker network disconnect "$RED" "$REPLICA" > /dev/null 2>&1 || true
docker network connect --alias mysql --alias mysql-replica "$RED" "$REPLICA" \
  || fallar "no se pudo conectar la réplica a $RED con el nombre mysql."
ok "Los servicios que se conectan a \"mysql\" ahora llegan a la réplica promovida"

paso "5/5" "Comprobando la aplicación (a través del gateway de EC2-Edge)"
OK=0
for _ in $(seq 1 10); do
  if API=$(api_salud) && grep -q '"db":"up"' <<< "$API"; then ok "API: $API"; OK=1; break; fi
  sleep 3
done
[ "$OK" = 1 ] || aviso "La API aún no responde con base de datos (o EC2-Edge no está desplegada)."

echo
echo "CONTINGENCIA ACTIVA: la réplica atiende lecturas y escrituras."
echo "  - No inicie el contenedor mysql ni ejecute deploy.sh core mientras dure."
echo "  - Para volver a la normalidad: ./scripts/ops/volver-a-primario.sh"

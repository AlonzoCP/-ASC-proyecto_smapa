#!/usr/bin/env bash
# =============================================================
# SMAPA - Termina una contingencia de MySQL (EC2-Core)
#
# Equivale a scripts/failover/volver-a-primario.ps1 de la Unidad 2:
#   1. Detiene los microservicios (nadie escribe durante el cambio).
#   2. Quita el nombre "mysql" a la réplica.
#   3. Enciende el primario, que copia lo escrito durante la contingencia
#      (GTID: sabe exactamente qué le falta).
#   4. La réplica vuelve a ser réplica, en solo lectura.
#   5. Levanta los microservicios y reanuda los respaldos con un completo.
#
# Uso (en EC2-Core): ./scripts/ops/volver-a-primario.sh [--confirmado]
# =============================================================
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck source=scripts/ops/comun.sh
source scripts/ops/comun.sh
C=(docker compose -f compose.core.yml)
RED=smapa-data-net
MICROSERVICIOS=(auth-clientes reclamos lecturas)

REPLICA=$("${C[@]}" ps -q mysql-replica)
[ -n "$REPLICA" ] || fallar "el contenedor mysql-replica no está en ejecución."
replica_promovida || fallar "no hay una contingencia activa (la réplica no está promovida)."

if [ "${1:-}" != "--confirmado" ]; then
  echo "Se detendrá la aplicación unos segundos para devolver el primario a su rol."
  echo "Para no recibir alertas en Telegram, antes se pueden silenciar en EC2-Edge:"
  echo "  docker compose -f compose.edge.yml exec alertmanager amtool silence add --alertmanager.url=http://localhost:9093 --duration=10m --comment='Fin de contingencia' alertname=~'.+'"
  read -r -p "    Escriba VOLVER para continuar: " R
  [ "$R" = VOLVER ] || { echo "Cancelado: no se modificó nada."; exit 0; }
fi

paso "1/6" "Deteniendo los microservicios"
"${C[@]}" stop "${MICROSERVICIOS[@]}" > /dev/null 2>&1
ok "Microservicios detenidos: nadie escribe durante el cambio"

paso "2/6" "Quitando el nombre \"mysql\" a la réplica"
docker network disconnect "$RED" "$REPLICA" > /dev/null 2>&1 || true
docker network connect --alias mysql-replica "$RED" "$REPLICA" || fallar "no se pudo reconectar la réplica a $RED."
ok "La réplica vuelve a llamarse solo \"mysql-replica\""

paso "3/6" "Encendiendo el primario y copiando los cambios de la contingencia"
"${C[@]}" up --detach --no-recreate --wait --wait-timeout 180 mysql > /dev/null 2>&1 \
  || fallar "el primario no quedó healthy: docker compose -f compose.core.yml logs mysql"
if ! failover_sql mysql alcanzar mysql-replica; then
  aviso "El primario quedó en solo lectura y los microservicios detenidos."
  aviso "Para seguir atendiendo con la réplica mientras se revisa: ./scripts/ops/promover-replica.sh --confirmado"
  fallar "no se pudo poner al día el primario (ver el mensaje de arriba)."
fi

paso "4/6" "La réplica vuelve a ser réplica del primario"
failover_sql mysql-replica replicar mysql \
  || aviso "La réplica no quedó replicando: docker compose -f compose.core.yml logs mysql-replica (el primario ya funciona)."

paso "5/6" "Levantando los microservicios"
"${C[@]}" up --detach --no-recreate --wait --wait-timeout 180 "${MICROSERVICIOS[@]}" > /dev/null 2>&1 \
  || fallar "los microservicios no quedaron healthy: docker compose -f compose.core.yml ps"
if API=$(api_salud); then ok "API: $API"; else aviso "La API aún no responde a través de EC2-Edge."; fi

paso "6/6" "Reanudando los respaldos con un respaldo completo nuevo"
"${C[@]}" up --detach --no-recreate backup > /dev/null 2>&1
sleep 10
if "${C[@]}" exec -T backup respaldo-completo.sh; then ok "Respaldos reanudados"
else aviso "El respaldo completo falló: docker compose -f compose.core.yml logs backup"; fi

echo
echo "Contingencia terminada: mysql es otra vez el primario y mysql-replica su réplica."

#!/usr/bin/env bash
set -euo pipefail

echo "[SMAPA] Deteniendo replicación y promoviendo mysql-replica a Primario..."
docker exec -i smapa-mysql-replica mysql -uroot -p"${MYSQL_ROOT_PASSWORD}" -e "
  STOP REPLICA;
  RESET REPLICA ALL;
  SET GLOBAL read_only = OFF;
  SET GLOBAL super_read_only = OFF;
"
echo "[SMAPA] Réplica promovida exitosamente. Recuerda actualizar DB_HOST en los servicios si aplica."
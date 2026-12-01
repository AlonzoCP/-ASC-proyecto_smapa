#!/usr/bin/env bash
set -euo pipefail

echo "[SMAPA] Reconfigurando mysql-replica como esclavo de mysql-primary..."
docker exec -i smapa-mysql-replica mysql -uroot -p"${MYSQL_ROOT_PASSWORD}" -e "
  SET GLOBAL super_read_only = ON;
  SET GLOBAL read_only = ON;
  CHANGE REPLICATION SOURCE TO
    SOURCE_HOST='mysql-primary',
    SOURCE_USER='${MYSQL_REPL_USER}',
    SOURCE_PASSWORD='${MYSQL_REPL_PASSWORD}',
    SOURCE_AUTO_POSITION=1,
    SOURCE_SSL=1;
  START REPLICA;
"
docker exec -i smapa-mysql-replica mysql -uroot -p"${MYSQL_ROOT_PASSWORD}" -e "SHOW REPLICA STATUS\G"
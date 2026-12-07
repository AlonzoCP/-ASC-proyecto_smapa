#!/bin/sh
# =============================================================
# SMAPA - Usuarios de servicio de MySQL (exporter, backup y replicador)
# y exigencia de TLS para el usuario de la aplicación
# Lo ejecuta deploy.ps1 dentro del contenedor mysql en cada despliegue.
# Es idempotente: crea el usuario si no existe y actualiza su contraseña
# si cambió en .env. Las contraseñas se leen de las variables del
# contenedor: no pasan por la línea de comandos del anfitrión.
# =============================================================
set -eu

# MYSQL_PWD evita poner la contraseña en la línea de comandos
MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot <<SQL
-- mysqld-exporter: solo lectura de estado (equivale al usuario
-- "exporter" de la Unidad 1). Máximo 3 conexiones simultáneas.
-- Solo puede conectarse desde smapa-data-net (172.29.30.0/24): igual que
-- en la Unidad 1, una contraseña filtrada no sirve desde otra red.
CREATE USER IF NOT EXISTS 'exporter'@'172.29.30.%' IDENTIFIED BY '${MYSQL_EXPORTER_PASSWORD}' WITH MAX_USER_CONNECTIONS 3;
ALTER USER 'exporter'@'172.29.30.%' IDENTIFIED BY '${MYSQL_EXPORTER_PASSWORD}';
GRANT PROCESS, REPLICATION CLIENT, SELECT ON *.* TO 'exporter'@'172.29.30.%';

-- backup: respaldos completos (lectura de la base smapa) e incrementales
-- (lectura de binlogs por la red). No puede modificar datos. Equivale al
-- usuario "backup" de la Unidad 1. Máximo 2 conexiones, solo desde data-net.
CREATE USER IF NOT EXISTS 'backup'@'172.29.30.%' IDENTIFIED BY '${MYSQL_BACKUP_PASSWORD}' WITH MAX_USER_CONNECTIONS 2;
ALTER USER 'backup'@'172.29.30.%' IDENTIFIED BY '${MYSQL_BACKUP_PASSWORD}';
GRANT SELECT, SHOW VIEW, TRIGGER, LOCK TABLES, EVENT ON \`${MYSQL_DATABASE}\`.* TO 'backup'@'172.29.30.%';
GRANT PROCESS, RELOAD, REPLICATION CLIENT, REPLICATION SLAVE ON *.* TO 'backup'@'172.29.30.%';
GRANT SHOW_ROUTINE ON *.* TO 'backup'@'172.29.30.%';

-- replicador: lo usa la réplica (mysql-replica) para leer los binlogs del
-- primario. Solo puede replicar, solo desde data-net y solo con conexión
-- cifrada (REQUIRE SSL). Equivale al usuario de replicación de vm-db2.
CREATE USER IF NOT EXISTS 'replicador'@'172.29.30.%' IDENTIFIED BY '${MYSQL_REPLICATION_PASSWORD}' REQUIRE SSL WITH MAX_USER_CONNECTIONS 2;
ALTER USER 'replicador'@'172.29.30.%' IDENTIFIED BY '${MYSQL_REPLICATION_PASSWORD}' REQUIRE SSL;
GRANT REPLICATION SLAVE ON *.* TO 'replicador'@'172.29.30.%';

-- Unidad 3 (Parte C): la aplicación solo puede conectarse por TLS. Los
-- microservicios verifican el certificado del servidor con la CA del equipo.
ALTER USER '${MYSQL_USER}'@'%' REQUIRE SSL;
FLUSH PRIVILEGES;
SQL

echo "Usuarios exporter, backup y replicador listos; la aplicación solo entra por TLS"

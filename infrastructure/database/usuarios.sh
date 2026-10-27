#!/bin/sh
# =============================================================
# SMAPA - Usuarios de servicio de MySQL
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
FLUSH PRIVILEGES;
SQL

echo "Usuario exporter listo"

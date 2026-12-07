#!/usr/bin/env bash
# =============================================================
# SMAPA - Despliegue en AWS (Unidad 3)
#
# Equivale a scripts/deploy/deploy.ps1 de la Unidad 2, separado por
# instancia. Ejecuta, en orden, lo que no puede ocurrir solo al arrancar
# los contenedores.
#
#   EC2-Core (primero):  ./scripts/ops/deploy.sh core
#     1. Verifica Docker y .env (APP_KEY y contraseñas internas se generan solas).
#     2. Construye las imágenes y descarga las publicadas.
#     3. Levanta MySQL y espera a que esté healthy.
#     4. Migraciones (una sola vez, desde auth-clientes), usuarios de
#        servicio de MySQL y réplica.
#     5. Solo la primera vez: seeder y datos de demostración.
#     6. Levanta microservicios, IA, respaldos y exporters.
#     7. Verifica.
#
#   EC2-Edge (después):  ./scripts/ops/deploy.sh edge
#     1. Verifica Docker, .env y los secretos de Telegram.
#     2. Construye las imágenes y descarga las publicadas.
#     3. Comprueba que llega a los puertos de EC2-Core.
#     4. Levanta gateway, frontend y monitoreo.
#     5. Verifica la aplicación, Grafana, Prometheus y Loki.
#
# Opciones:
#   --reiniciar           borra los datos de ESA instancia y despliega desde cero
#   --sin-construir       usa las imágenes que ya existen
#   --renovar-tls-mysql   (core) genera CA y certificado de MySQL nuevos
#
# Unidad 3 (Parte C): los secretos se leen de Parameter Store
# (/smapa/<instancia>/*, SecureString con la llave KMS del equipo) y se
# escriben en .env antes de levantar los contenedores. En core se preparan
# además los certificados de MySQL para que la aplicación use TLS.
#
# Se puede ejecutar todas las veces que se quiera: si la base ya tiene
# datos, no los vuelve a cargar.
# =============================================================
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck source=scripts/ops/comun.sh
source scripts/ops/comun.sh

NODO="${1:-}"; shift || true
REINICIAR=0; CONSTRUIR=1; RENOVAR_TLS=""
for a in "$@"; do
  case "$a" in
    --reiniciar) REINICIAR=1 ;;
    --sin-construir) CONSTRUIR=0 ;;
    --renovar-tls-mysql) RENOVAR_TLS=renovar ;;
    *) fallar "opción desconocida: $a" "Uso: ./scripts/ops/deploy.sh core|edge [--reiniciar] [--sin-construir] [--renovar-tls-mysql]" ;;
  esac
done
[[ "$NODO" == "core" || "$NODO" == "edge" ]] || fallar "falta indicar la instancia." "Uso: ./scripts/ops/deploy.sh core|edge [--reiniciar] [--sin-construir]"

ARCHIVO="compose.$NODO.yml"
compose() { docker compose -f "$ARCHIVO" "$@" || fallar "falló: docker compose -f $ARCHIVO $*" "Revise los registros con: docker compose -f $ARCHIVO logs <servicio>"; }

echo "============================================================="
echo " SMAPA - Despliegue Unidad 3 en AWS - instancia: $NODO"
echo "============================================================="

# -------------------------------------------------------------
# 1. Requisitos
# -------------------------------------------------------------
TOTAL=$([ "$NODO" = core ] && echo 7 || echo 5)
paso "1/$TOTAL" "Verificando requisitos"
command -v docker > /dev/null || fallar "no se encontró Docker." "Instálelo (lo hace el script de arranque de la instancia) y vuelva a ejecutar."
docker info --format '{{.ServerVersion}}' > /dev/null 2>&1 || fallar "no se puede usar Docker." "¿Está en el grupo docker? Cierre la sesión SSH y vuelva a entrar."
ok "Docker $(docker info --format '{{.ServerVersion}}')"

preparar_env
traer_secretos "$NODO"
if [ "$NODO" = core ]; then
  for k in MYSQL_EXPORTER_PASSWORD MYSQL_BACKUP_PASSWORD MYSQL_REPLICATION_PASSWORD; do
    if pendiente "$(leer_env "$k")"; then escribir_env "$k" "$(nueva_clave)"; ok "Contraseña generada en .env: $k"; fi
  done
  if pendiente "$(leer_env APP_KEY)"; then escribir_env APP_KEY "$(nueva_app_key)"; ok "APP_KEY generada en .env"; fi
  exigir_env APP_KEY DB_PASSWORD MYSQL_ROOT_PASSWORD MYSQL_EXPORTER_PASSWORD MYSQL_BACKUP_PASSWORD MYSQL_REPLICATION_PASSWORD
  preparar_tls_mysql $RENOVAR_TLS
else
  exigir_env GRAFANA_ADMIN_PASSWORD
fi
ok "Archivo .env completo"

IP_CORE=$(leer_env EC2_CORE_PRIVATE_IP); IP_CORE=${IP_CORE:-172.31.101.10}
IP_EDGE=$(leer_env EC2_EDGE_PRIVATE_IP); IP_EDGE=${IP_EDGE:-172.31.100.10}
PUERTO=$(leer_env GATEWAY_PORT); PUERTO=${PUERTO:-80}

if [ "$NODO" = core ]; then
  # Segunda ubicación de los respaldos (en la Parte C se reemplaza por S3)
  DIR_RESPALDOS=$(leer_env BACKUP_HOST_DIR); DIR_RESPALDOS=${DIR_RESPALDOS:-./backups}
  mkdir -p "$DIR_RESPALDOS"
  ok "Carpeta de respaldos en la instancia: $(cd "$DIR_RESPALDOS" && pwd)"
  if replica_promovida; then
    fallar "hay una contingencia de MySQL activa (la réplica está promovida)." "Primero termine la contingencia: ./scripts/ops/volver-a-primario.sh"
  fi
else
  # Secretos de Telegram: archivos fuera de Git que Alertmanager lee en /run/secrets
  mkdir -p secrets && chmod 700 secrets
  TOKEN=$(leer_env TELEGRAM_BOT_TOKEN); CHAT=$(leer_env TELEGRAM_CHAT_ID)
  if ! pendiente "$TOKEN" && [[ "$CHAT" =~ ^-?[0-9]+$ ]]; then
    printf '%s' "$TOKEN" > secrets/telegram_bot_token; printf '%s' "$CHAT" > secrets/telegram_chat_id
    TELEGRAM=1; ok "Secretos de Telegram preparados"
  else
    printf 'sin-configurar' > secrets/telegram_bot_token; printf '0' > secrets/telegram_chat_id
    TELEGRAM=0; aviso "Telegram sin configurar: las alertas se verán en Grafana, pero no llegarán al grupo."
  fi
  # Alertmanager corre sin root (usuario nobody): debe poder leerlos
  chmod 644 secrets/telegram_bot_token secrets/telegram_chat_id
fi

compose config --quiet
ok "$ARCHIVO válido"

# -------------------------------------------------------------
# 2. Reinicio opcional, imágenes
# -------------------------------------------------------------
if [ "$REINICIAR" = 1 ]; then
  paso "2/$TOTAL" "Reinicio completo de $NODO (se borrarán sus datos)"
  read -r -p "    Escriba REINICIAR para confirmar: " R
  [ "$R" = "REINICIAR" ] || { aviso "Cancelado."; exit 0; }
  compose --profile recursos down --volumes --remove-orphans
  ok "Contenedores y volúmenes de $NODO eliminados"
  if [ "$NODO" = core ] && [ -n "$(ls -A "$DIR_RESPALDOS" 2>/dev/null)" ]; then
    ANTERIOR="${DIR_RESPALDOS%/}-anterior-$(date +%Y%m%d-%H%M%S)"
    mv "$DIR_RESPALDOS" "$ANTERIOR" && mkdir -p "$DIR_RESPALDOS"
    ok "Respaldos de la base anterior guardados en $ANTERIOR"
  fi
fi

if [ "$CONSTRUIR" = 1 ]; then
  paso "2/$TOTAL" "Construyendo imágenes (la primera vez tarda varios minutos)"
  compose build
  ok "Imágenes construidas"
else
  paso "2/$TOTAL" "Construcción omitida (--sin-construir)"
fi
# Las imágenes publicadas se descargan ANTES de levantar nada: si una
# etiqueta no existe, el error aparece aquí y nombra la imagen.
compose pull --ignore-buildable --quiet
ok "Imágenes publicadas descargadas"

# =============================================================
# EC2-CORE
# =============================================================
if [ "$NODO" = core ]; then
  paso "3/7" "Iniciando MySQL"
  compose up --detach --wait --wait-timeout 180 mysql
  recargar_tls_mysql mysql
  ok "MySQL healthy, con TLS (certificados de $TLS_MYSQL_DIR)"

  # ¿La base ya tiene datos? Si la tabla de migraciones no existe,
  # "migrate:status" termina con error: es la primera vez.
  if docker compose -f "$ARCHIVO" run --rm --no-deps auth-clientes php artisan migrate:status > /dev/null 2>&1; then
    PRIMERA_VEZ=0
  else
    PRIMERA_VEZ=1
  fi

  # Los tres servicios comparten la base y las mismas migraciones: se
  # ejecutan una sola vez, desde auth-clientes (si cada réplica migrara al
  # arrancar, varias intentarían crear las mismas tablas a la vez).
  paso "4/7" "Migraciones, usuarios de servicio y réplica"
  compose run --rm --no-deps auth-clientes php artisan migrate --force
  ok "Esquema de base de datos al día"

  # Usuarios exporter, backup y replicador. El script corre dentro del
  # contenedor y lee las contraseñas de sus variables (no pasan por la consola).
  compose cp infrastructure/database/usuarios.sh mysql:/tmp/usuarios.sh
  compose exec -T mysql sh -c "tr -d '\\015' < /tmp/usuarios.sh | sh && rm -f /tmp/usuarios.sh"
  ok "Usuarios de servicio listos: exporter, backup y replicador"

  # Réplica: la primera vez copia la base completa; después solo comprueba
  compose up --detach --wait --wait-timeout 180 mysql-replica
  compose cp infrastructure/database/replica.sh mysql-replica:/tmp/replica.sh
  compose exec -T mysql-replica sh -c "tr -d '\\015' < /tmp/replica.sh | sh && rm -f /tmp/replica.sh"
  recargar_tls_mysql mysql-replica
  ok "Réplica de MySQL replicando en solo lectura"

  if [ "$PRIMERA_VEZ" = 1 ]; then
    paso "5/7" "Cargando datos iniciales (primera ejecución)"
    compose run --rm --no-deps reclamos php artisan db:seed --force
    ok "Seeder de Laravel cargado"
    if [ -f infrastructure/database/datos-demo.sql ]; then
      compose cp infrastructure/database/datos-demo.sql mysql:/tmp/datos-demo.sql
      compose exec -T mysql sh -c 'MYSQL_PWD=$MYSQL_ROOT_PASSWORD mysql -uroot --default-character-set=utf8mb4 $MYSQL_DATABASE < /tmp/datos-demo.sql && rm -f /tmp/datos-demo.sql'
      ok "Datos de demostración importados (ficticios)"
    else
      aviso "No se encontró infrastructure/database/datos-demo.sql; se omiten."
    fi
  else
    paso "5/7" "Datos iniciales: la base ya tiene datos, no se modifican"
  fi

  paso "6/7" "Iniciando microservicios, IA, respaldos y exporters"
  # Con certificados nuevos, los microservicios deben volver a montar ca.pem
  if [ "$TLS_MYSQL_NUEVO" = 1 ]; then
    compose up --detach --wait --wait-timeout 300 --force-recreate auth-clientes reclamos lecturas
  fi
  compose up --detach --wait --wait-timeout 300
  ok "Todos los servicios de core healthy"

  paso "7/7" "Verificando"
  for p in 9001 9002 9003 9004 9005 9006 8000 9104 9105 12345; do
    if timeout 3 bash -c "</dev/tcp/$IP_CORE/$p" 2>/dev/null; then ok "Puerto $p escuchando en $IP_CORE"
    else aviso "Puerto $p no responde en $IP_CORE"; fi
  done
  if TLS=$(tls_app_mysql 2>/dev/null) && [[ "$TLS" == TLS* ]]; then ok "Aplicación → MySQL cifrado: $TLS"
  else aviso "La conexión de la aplicación a MySQL no usa TLS: ${TLS:-sin respuesta}"; fi
  if IA=$(curl -fsS -m 5 "http://$IP_CORE:8000/health" 2>/dev/null); then ok "IA: $IA"; else aviso "La IA no responde en http://$IP_CORE:8000/health"; fi
  ULTIMOS=$(docker compose -f "$ARCHIVO" exec -T backup tail -n 3 /respaldos/respaldos.log 2>/dev/null || true)
  if grep -Eq '\[(COMPLETO|INCREMENTAL)\] OK' <<< "$ULTIMOS"; then
    ok "Respaldos funcionando. Últimas líneas del registro:"; sed 's/^/        /' <<< "$ULTIMOS"
  else
    aviso "Los respaldos aún no registran un ciclo correcto: docker compose -f $ARCHIVO logs backup"
  fi
  echo
  docker compose -f "$ARCHIVO" ps --format 'table {{.Name}}\t{{.Status}}'
  cat <<EOF

=============================================================
 EC2-Core lista. Siguiente paso, en EC2-Edge:
   cd /opt/smapa && ./scripts/ops/deploy.sh edge
 Réplica de MySQL (si el primario falla):
   ./scripts/ops/promover-replica.sh   y después   ./scripts/ops/volver-a-primario.sh
=============================================================
EOF
  exit 0
fi

# =============================================================
# EC2-EDGE
# =============================================================
paso "3/5" "Comprobando que EC2-Edge llega a EC2-Core ($IP_CORE)"
FALTAN=()
for p in 9001 9002 9003 9004 9005 9006 8000 9104 9105 12345; do
  timeout 3 bash -c "</dev/tcp/$IP_CORE/$p" 2>/dev/null || FALTAN+=("$p")
done
if [ "${#FALTAN[@]}" -eq 0 ]; then ok "Los 10 puertos de core responden"
else aviso "No responden en $IP_CORE: ${FALTAN[*]} (¿se ejecutó primero deploy.sh core? ¿lo permiten los Security Groups?)"; fi

paso "4/5" "Iniciando gateway, frontend y monitoreo"
compose up --detach --wait --wait-timeout 240
# Prometheus y Alertmanager leen su configuración solo al arrancar
compose restart prometheus alertmanager
compose up --detach --wait --wait-timeout 120 prometheus alertmanager
ok "Servicios de edge healthy; Prometheus y Alertmanager con la configuración vigente"
# Unidad 3 (Parte B): cAdvisor se retiro (corria en modo privileged).

paso "5/5" "Verificando la aplicación y el monitoreo"
BASE="http://127.0.0.1:$PUERTO"
curl -fsS -m 10 "$BASE/health" > /dev/null || fallar "el gateway no responde en $BASE/health"
ok "Gateway responde"
API=$(curl -fsS -m 10 "$BASE/api/health") || fallar "la API no responde en $BASE/api/health" "¿Está desplegada EC2-Core? ¿Llegan los puertos 9001-9006?"
ok "API: $API"
ok "Frontend: HTTP $(curl -s -o /dev/null -w '%{http_code}' -m 10 "$BASE/")"
if G=$(curl -fsS -m 10 http://127.0.0.1:3000/api/health); then ok "Grafana: $(tr -d '\n ' <<< "$G")"; else aviso "Grafana no responde en 127.0.0.1:3000"; fi

json() { python3 -c "import json,sys; d=json.load(sys.stdin); $1"; }
for _ in $(seq 1 12); do
  T=$(curl -fsS -m 10 'http://127.0.0.1:9090/api/v1/targets?state=active' || echo '{}')
  [ "$(json 'print(sum(1 for t in d.get("data",{}).get("activeTargets",[]) if t["health"]=="unknown"))' <<< "$T")" = 0 ] && break
  sleep 5
done
ok "Prometheus: $(json 'a=d["data"]["activeTargets"]; print(sum(t["health"]=="up" for t in a), "de", len(a), "objetivos arriba")' <<< "$T")"
json 'print("\n".join("    !   Objetivo abajo: %s %s (%s)" % (t["labels"]["job"], t["labels"].get("instance",""), t.get("lastError","")) for t in d["data"]["activeTargets"] if t["health"]!="up"))' <<< "$T"

LINEAS=0
for _ in $(seq 1 12); do
  R=$(curl -fsS -m 5 'http://127.0.0.1:9090/api/v1/query?query=sum(loki_distributor_lines_received_total)' || echo '{}')
  LINEAS=$(json 'r=d.get("data",{}).get("result",[]); print(int(float(r[0]["value"][1])) if r else 0)' <<< "$R")
  [ "$LINEAS" -gt 0 ] && break; sleep 5
done
if [ "$LINEAS" -gt 0 ]; then ok "Logs: Loki ya recibió $LINEAS líneas (dashboard SMAPA - Logs)"; else aviso "Loki aún no recibe logs: docker compose -f $ARCHIVO logs alloy"; fi

SUFIJO=""; [ "$PUERTO" = 80 ] || SUFIJO=":$PUERTO"
echo
docker compose -f "$ARCHIVO" ps --format 'table {{.Name}}\t{{.Status}}'
cat <<EOF

=============================================================
 SMAPA disponible en http://<IP pública de EC2-Edge>$SUFIJO
   Panel Interno:     admin@smapa.cl / admin123
   Sucursal Virtual:  RUT 15432876-5 / Demo2026!Smapa
 Monitoreo (solo por túnel SSH, desde tu equipo):
   ssh -L 3000:127.0.0.1:3000 -L 9090:127.0.0.1:9090 smapa-edge
   Grafana:     http://localhost:3000  (usuario admin, contraseña de .env)
   Prometheus:  http://localhost:9090
EOF
[ "$TELEGRAM" = 1 ] || echo " Telegram: sin configurar (TELEGRAM_* en .env)"
echo "============================================================="

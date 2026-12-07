#!/usr/bin/env bash
# =============================================================
# SMAPA - Funciones comunes de los scripts de operación (Unidad 3)
# Se carga con "source" desde deploy.sh y los scripts de failover.
# Todos trabajan desde la raíz del repositorio (/opt/smapa en las EC2).
# =============================================================

if [ -t 1 ]; then
  C_PASO=$'\e[36m'; C_OK=$'\e[32m'; C_AVISO=$'\e[33m'; C_ERR=$'\e[31m'; C_FIN=$'\e[0m'
else
  C_PASO=''; C_OK=''; C_AVISO=''; C_ERR=''; C_FIN=''
fi

paso()   { printf '\n%s[%s] %s%s\n' "$C_PASO" "$1" "$2" "$C_FIN"; }
ok()     { printf '    %sOK%s  %s\n' "$C_OK" "$C_FIN" "$*"; }
aviso()  { printf '    %s!%s   %s\n' "$C_AVISO" "$C_FIN" "$*"; }
fallar() {
  printf '\n    %sERROR:%s %s\n' "$C_ERR" "$C_FIN" "$1" >&2
  [ -n "${2:-}" ] && printf '    %s\n' "$2" >&2
  exit 1
}

# Valor de una variable del archivo .env (sin comillas). Vacío si no existe.
leer_env() {
  [ -f .env ] || return 0
  grep -E "^$1=" .env | tail -n 1 | cut -d= -f2- | sed -e 's/^["'\'']//' -e 's/["'\'']$//' || true
}

# Reemplaza (o agrega) KEY=valor en .env conservando el resto del archivo
escribir_env() {
  local clave="$1" valor="$2" tmp
  tmp=$(mktemp)
  awk -v k="$clave" -v v="$valor" 'BEGIN{h=0} $0 ~ "^"k"=" {print k"="v; h=1; next} {print} END{if(!h) print k"="v}' .env > "$tmp"
  cat "$tmp" > .env && rm -f "$tmp"
}

# ¿El valor sigue siendo el de la plantilla?
pendiente() { case "${1:-}" in ""|cambiar-*|base64:cambiar*) return 0 ;; *) return 1 ;; esac; }

# Contraseña aleatoria de letras y números (sin caracteres que Compose o sh interpreten)
nueva_clave() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | cut -c1-24; }

# Clave de cifrado de Laravel
nueva_app_key() { echo "base64:$(openssl rand -base64 32)"; }

# Crea .env desde la plantilla (primera vez) o agrega las variables nuevas
# que falten. Cada instancia tiene su propio .env con lo que necesita.
preparar_env() {
  if [ ! -f .env ]; then
    cp .env.example .env
    chmod 600 .env
    escribir_env APP_KEY "$(nueva_app_key)"
    for k in MYSQL_EXPORTER_PASSWORD MYSQL_BACKUP_PASSWORD MYSQL_REPLICATION_PASSWORD; do
      escribir_env "$k" "$(nueva_clave)"
    done
    aviso "Se creó .env desde .env.example (permisos 600), con una APP_KEY nueva."
    aviso "Complete los valores \"cambiar-...\" que pide esta instancia y vuelva a ejecutar."
    exit 1
  fi
  local k nuevas=()
  while IFS='=' read -r k _; do
    [[ "$k" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
    grep -qE "^$k=" .env || nuevas+=("$k")
  done < .env.example
  if [ "${#nuevas[@]}" -gt 0 ]; then
    printf '\n# Agregadas por deploy.sh (%s): ver .env.example\n' "$(date +%F)" >> .env
    for k in "${nuevas[@]}"; do grep -E "^$k=" .env.example | tail -n 1 >> .env; done
    aviso "Se agregaron variables nuevas a .env: ${nuevas[*]}"
  fi
}

# Exige que estas variables tengan un valor real y sin caracteres conflictivos
exigir_env() {
  local k v faltan=()
  for k in "$@"; do
    v=$(leer_env "$k")
    if pendiente "$v"; then faltan+=("$k"); continue; fi
    case "$v" in *[\$\'\"\\\ ]*) fallar "$k no puede contener \$, comillas, barras invertidas ni espacios." "Edite .env y vuelva a ejecutar." ;; esac
  done
  [ "${#faltan[@]}" -eq 0 ] || fallar "complete estas variables en .env: ${faltan[*]}" "Edite .env (nano .env) y vuelva a ejecutar."
}

# ¿La réplica de MySQL responde al nombre "mysql"? (contingencia activa)
replica_promovida() {
  local id
  id=$(docker compose -f compose.core.yml ps -q mysql-replica 2>/dev/null || true)
  [ -n "$id" ] || return 1
  docker inspect "$id" --format '{{range $k, $v := .NetworkSettings.Networks}}{{if eq $k "smapa-data-net"}}{{json $v.Aliases}}{{json $v.DNSNames}}{{end}}{{end}}' \
    | grep -q '"mysql"'
}

# Ejecuta infrastructure/database/failover.sh dentro de un contenedor MySQL de core
failover_sql() {   # failover_sql <servicio> <acción> [host]
  docker compose -f compose.core.yml cp infrastructure/database/failover.sh "$1:/tmp/failover.sh" > /dev/null
  docker compose -f compose.core.yml exec -T "$1" sh -c "tr -d '\\015' < /tmp/failover.sh > /tmp/f.sh && sh /tmp/f.sh $2 ${3:-}"
}

# Comprueba la API a través del gateway de EC2-Edge (desde EC2-Core)
api_salud() {
  local ip puerto
  ip=$(leer_env EC2_EDGE_PRIVATE_IP); ip=${ip:-172.31.100.10}
  puerto=$(leer_env GATEWAY_PORT); puerto=${puerto:-80}
  curl -fsSkL -m 5 "http://$ip:$puerto/api/health"
}

# =============================================================
# Unidad 3 (Parte C): secretos en Parameter Store
# Cada secreto es un parámetro SecureString cifrado con la llave KMS del
# equipo (alias/equipo-2-smapa), con el nombre /smapa/<instancia>/<VARIABLE>.
# Parameter Store es la fuente de verdad: deploy.sh los lee con el rol de
# la instancia (solo lectura) y los escribe en .env (permisos 600, disco
# cifrado) justo antes de levantar los contenedores. Para cambiar un
# secreto se cambia en Parameter Store y se vuelve a desplegar.
# =============================================================
SSM_PREFIJO=/smapa

secretos_de() {   # secretos_de <core|edge>
  case "$1" in
    core) echo "APP_KEY DB_PASSWORD MYSQL_ROOT_PASSWORD MYSQL_EXPORTER_PASSWORD MYSQL_BACKUP_PASSWORD MYSQL_REPLICATION_PASSWORD" ;;
    edge) echo "GRAFANA_ADMIN_PASSWORD TELEGRAM_BOT_TOKEN TELEGRAM_CHAT_ID" ;;
  esac
}

# Trae los secretos de Parameter Store a .env sin mostrarlos. Si no puede
# leerlos (sin AWS CLI, sin rol o sin red), avisa y sigue con los de .env.
traer_secretos() {   # traer_secretos <core|edge>
  local nodo="$1" salida nombre valor n=0
  if ! command -v aws > /dev/null; then
    aviso "AWS CLI no está instalada: se usan los secretos de .env (instálela con: sudo snap install aws-cli --classic)"
    return 0
  fi
  if ! salida=$(AWS_REGION=us-east-1 AWS_PAGER="" aws ssm get-parameters-by-path --path "$SSM_PREFIJO/$nodo/" \
        --with-decryption --query 'Parameters[].[Name,Value]' --output text 2> /dev/null); then
    aviso "No se pudo leer Parameter Store ($SSM_PREFIJO/$nodo/): se usan los secretos de .env"
    return 0
  fi
  while IFS=$'\t' read -r nombre valor; do
    [ -n "$nombre" ] && [ "$nombre" != None ] || continue
    escribir_env "${nombre##*/}" "$valor"
    n=$((n + 1))
  done <<< "$salida"
  chmod 600 .env
  if [ "$n" -eq 0 ]; then
    aviso "Parameter Store no tiene secretos en $SSM_PREFIJO/$nodo/ (súbalos con: ./scripts/ops/secretos.sh subir $nodo)"
  else
    ok "$n secretos leídos de Parameter Store ($SSM_PREFIJO/$nodo/, cifrados con KMS)"
  fi
}

# =============================================================
# Unidad 3 (Parte C): TLS entre los microservicios y MySQL
# Una CA propia firma el certificado de MySQL (válido para "mysql" y
# "mysql-replica", también tras un failover). Laravel verifica ese
# certificado con la CA (y el nombre del servidor), y el usuario de la
# aplicación tiene REQUIRE SSL. La llave privada de la CA no se guarda:
# para renovar se generan CA y certificado nuevos (deploy.sh --renovar-tls-mysql).
# =============================================================
TLS_MYSQL_DIR=secrets/mysql-tls
TLS_MYSQL_NUEVO=0

preparar_tls_mysql() {   # preparar_tls_mysql [renovar]
  local d="$TLS_MYSQL_DIR" t
  if [ "${1:-}" != renovar ] && [ -s "$d/ca.pem" ] && [ -s "$d/server-cert.pem" ] && [ -e "$d/server-key.pem" ] \
     && openssl x509 -in "$d/server-cert.pem" -noout -checkend 2592000 > /dev/null; then
    ok "TLS de MySQL: certificado vigente hasta $(openssl x509 -in "$d/server-cert.pem" -noout -enddate | cut -d= -f2)"
    return 0
  fi
  sudo -n true 2> /dev/null || fallar "se necesita sudo sin contraseña para preparar los certificados de MySQL."
  sudo rm -rf "$d"
  mkdir -p secrets "$d" && chmod 700 secrets && chmod 755 "$d"
  t=$(mktemp -d)
  openssl ecparam -name prime256v1 -genkey -noout -out "$t/ca.key" 2> /dev/null
  openssl req -x509 -new -key "$t/ca.key" -sha256 -days 1825 -subj "/O=SMAPA/CN=SMAPA MySQL CA" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" -out "$d/ca.pem"
  openssl ecparam -name prime256v1 -genkey -noout 2> /dev/null | openssl pkcs8 -topk8 -nocrypt -out "$d/server-key.pem"
  openssl req -new -key "$d/server-key.pem" -subj "/O=SMAPA/CN=mysql" -out "$t/server.csr"
  printf '%s\n' "basicConstraints=CA:FALSE" "keyUsage=critical,digitalSignature" "extendedKeyUsage=serverAuth" \
    "subjectAltName=DNS:mysql,DNS:mysql-replica,DNS:smapa-mysql-primary,DNS:smapa-mysql-replica" > "$t/ext"
  openssl x509 -req -in "$t/server.csr" -CA "$d/ca.pem" -CAkey "$t/ca.key" -set_serial "0x$(openssl rand -hex 16)" \
    -sha256 -days 825 -extfile "$t/ext" -out "$d/server-cert.pem" 2> /dev/null
  rm -rf "$t"   # la llave de la CA no queda guardada en ninguna parte
  openssl verify -CAfile "$d/ca.pem" "$d/server-cert.pem" > /dev/null || fallar "el certificado de MySQL no se pudo verificar."
  chmod 444 "$d/ca.pem" "$d/server-cert.pem"
  # mysqld corre como el usuario mysql (uid 999) dentro del contenedor
  sudo chown 999:999 "$d/server-key.pem" && sudo chmod 400 "$d/server-key.pem"
  # shellcheck disable=SC2034  # lo usa deploy.sh
  TLS_MYSQL_NUEVO=1
  ok "TLS de MySQL: CA y certificado nuevos (ECDSA P-256, vence $(openssl x509 -in "$d/server-cert.pem" -noout -enddate | cut -d= -f2))"
}

# Hace que un MySQL en ejecución vuelva a leer sus certificados
recargar_tls_mysql() {   # recargar_tls_mysql <servicio>
  docker compose -f compose.core.yml exec -T "$1" sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -e "ALTER INSTANCE RELOAD TLS"' > /dev/null
}

# ¿La conexión de la aplicación a MySQL va cifrada? Imprime la versión de TLS
tls_app_mysql() {   # tls_app_mysql [servicio]
  docker compose -f compose.core.yml exec -T "${1:-auth-clientes}" php -r '
    $p = new PDO("mysql:host=".getenv("DB_HOST").";dbname=".getenv("DB_DATABASE"), getenv("DB_USERNAME"), getenv("DB_PASSWORD"),
                 [PDO::MYSQL_ATTR_SSL_CA => getenv("MYSQL_ATTR_SSL_CA")]);
    $s = $p->query("SHOW SESSION STATUS WHERE Variable_name IN (\"Ssl_version\",\"Ssl_cipher\")")->fetchAll(PDO::FETCH_KEY_PAIR);
    echo ($s["Ssl_version"] ?: "SIN-TLS"), " ", $s["Ssl_cipher"], PHP_EOL;'
}

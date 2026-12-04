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

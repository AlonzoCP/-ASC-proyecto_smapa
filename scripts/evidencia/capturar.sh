#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2
# Captura de evidencia ANTES / DESPUES (Parte E del enunciado).
#
# El MISMO script y los MISMOS nombres de archivo en las dos fases,
# para que la comparacion sea directa. Cada archivo guarda la fecha,
# el equipo donde se ejecuto, el comando exacto y su salida.
#
# Uso:  ./capturar.sh <antes|despues> <ambito> [destino]
#
#   Ambito     Donde se ejecuta            Que captura
#   aws        CloudShell                  instancias, IMDS, rol, Security Groups,
#                                          subredes, rutas, NACL, discos, Elastic IP
#   host       EC2-Edge y EC2-Core (sudo)  Lynis, sshd, puertos, servicios, firewall,
#                                          DOCKER-USER, fail2ban, actualizaciones,
#                                          seguridad de cada contenedor
#   imagenes   EC2-Edge y EC2-Core (sudo)  Trivy sobre las imagenes en ejecucion
#   interno    EC2-Edge                    nmap hacia EC2-Core (solo su IP)
#   externo    PC del equipo               nmap, cabeceras HTTP, login generico y
#                                          testssl.sh contra la IP publica o el dominio
#   gitleaks   Cualquier equipo, en la     gitleaks sobre TODO el historial de Git
#              raiz del repositorio
#   cripto     EC2-Core y EC2-Edge, en     TLS de la aplicacion a MySQL, REQUIRE SSL,
#              /opt/smapa (sin sudo)       certificado, replica, secretos de
#                                          Parameter Store vs .env (sin valores)
#
# Ejemplos:
#   ./capturar.sh antes aws                      (CloudShell)
#   sudo ./capturar.sh antes host                (en cada instancia)
#   sudo ./capturar.sh antes imagenes            (en cada instancia)
#   ./capturar.sh antes interno                  (en EC2-Edge)
#   ./capturar.sh antes externo 3.91.10.20       (PC; despues: el dominio)
#   ./capturar.sh antes gitleaks                 (raiz del repositorio)
#
# Salida: ~/evidencia/<fase>/<ambito>[-<equipo>]/NN-nombre.txt
# y un .tar.gz listo para descargar y copiar a docs/evidencia/.
#
# Reglas: los escaneos apuntan SOLO a las IPs del equipo 2 (la VPC por
# defecto la usan otros equipos). Nunca se guardan contrasenas ni .env.
# =============================================================
set -uo pipefail

FASE="${1:-}"; AMBITO="${2:-}"; DESTINO="${3:-}"
case "$FASE" in antes|despues) ;; *) sed -n '2,43p' "$0"; exit 1 ;; esac

IP_CORE="${IP_CORE:-172.31.101.10}"
VERSION_TRIVY="${VERSION_TRIVY:-0.77.0}"
VERSION_GITLEAKS="${VERSION_GITLEAKS:-8.30.1}"
VERSION_TESTSSL="${VERSION_TESTSSL:-v3.2.5}"
HERRAMIENTAS="${HERRAMIENTAS:-$HOME/.cache/smapa-herramientas}"
# Tipo de escaneo TCP de nmap: -sS (SYN, necesita root) o -sT (conexion completa,
# para entornos sin sockets crudos). Velocidad minima para que -p- no tarde horas
# contra puertos filtrados por el Security Group.
NMAP_SCAN="${NMAP_SCAN:--sS}"
NMAP_RAPIDO=(--min-rate 1000 --max-retries 1 -T4)

EQUIPO=$(hostname -s 2>/dev/null || uname -n 2>/dev/null || echo desconocido)
[ -n "${AWS_EXECUTION_ENV:-}" ] && EQUIPO="cloudshell"
USUARIO_REAL="${SUDO_USER:-$(id -un)}"
HOME_REAL=$(getent passwd "$USUARIO_REAL" | cut -d: -f6); HOME_REAL="${HOME_REAL:-$HOME}"
case "$AMBITO" in
  host|imagenes|cripto) CARPETA="$HOME_REAL/evidencia/$FASE/$AMBITO-$EQUIPO" ;;
  *)             CARPETA="$HOME_REAL/evidencia/$FASE/$AMBITO" ;;
esac
mkdir -p "$CARPETA"
N=0

# ev <nombre> <comando...>: ejecuta y guarda fecha, equipo, comando y salida
ev() {
  N=$((N + 1))
  local archivo; archivo=$(printf '%s/%02d-%s.txt' "$CARPETA" "$N" "$1"); shift
  {
    echo "# Fecha:   $(date -Is)"
    echo "# Equipo:  $EQUIPO ($USUARIO_REAL)"
    printf '# Comando:'; printf ' %q' "$@"; echo; echo
    "$@" 2>&1; local rc=$?
    echo; echo "# Codigo de salida: $rc"
  } > "$archivo"
  printf '    %s\n' "${archivo#"$HOME_REAL"/}"
}
# evsh <nombre> '<comando de shell>': igual, para comandos con tuberias
evsh() { local n="$1"; shift; ev "$n" bash -c "$1"; }

requiere_root() { [ "$(id -u)" = 0 ] || { echo "Este ambito necesita sudo: sudo $0 $FASE $AMBITO"; exit 1; }; }
instalar_apt() { local falta=(); for p in "$@"; do dpkg -s "$p" >/dev/null 2>&1 || falta+=("$p"); done
  [ ${#falta[@]} -eq 0 ] || { apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${falta[@]}" >/dev/null; }; }

# Descarga una herramienta desde GitHub y comprueba su checksum oficial
descargar_verificado() {  # <url_base> <archivo> <archivo_checksums> <destino>
  local base="$1" archivo="$2" sumas="$3" dest="$4"
  mkdir -p "$dest"
  ( cd "$dest" && curl -fsSLO "$base/$archivo" && curl -fsSLO "$base/$sumas" \
      && grep " $archivo\$" "$sumas" | sha256sum -c - >/dev/null \
      && tar -xzf "$archivo" && rm -f "$archivo" ) \
    || { echo "No se pudo descargar o verificar $archivo"; exit 1; }
}

trivy_bin() {
  local d="$HERRAMIENTAS/trivy-$VERSION_TRIVY"
  [ -x "$d/trivy" ] || descargar_verificado \
    "https://github.com/aquasecurity/trivy/releases/download/v$VERSION_TRIVY" \
    "trivy_${VERSION_TRIVY}_Linux-64bit.tar.gz" "trivy_${VERSION_TRIVY}_checksums.txt" "$d"
  echo "$d/trivy"
}
gitleaks_bin() {
  local d="$HERRAMIENTAS/gitleaks-$VERSION_GITLEAKS"
  [ -x "$d/gitleaks" ] || descargar_verificado \
    "https://github.com/gitleaks/gitleaks/releases/download/v$VERSION_GITLEAKS" \
    "gitleaks_${VERSION_GITLEAKS}_linux_x64.tar.gz" "gitleaks_${VERSION_GITLEAKS}_checksums.txt" "$d"
  echo "$d/gitleaks"
}
testssl_bin() {
  local d="$HERRAMIENTAS/testssl-$VERSION_TESTSSL"
  [ -x "$d/testssl.sh" ] || git clone -q --depth 1 --branch "$VERSION_TESTSSL" \
    https://github.com/testssl/testssl.sh.git "$d" || { echo "No se pudo descargar testssl.sh"; exit 1; }
  echo "$d/testssl.sh"
}

empaquetar() {
  local tgz; tgz="$HOME_REAL/evidencia-$FASE-$(basename "$CARPETA").tar.gz"
  tar -czf "$tgz" -C "$HOME_REAL/evidencia" "$FASE/$(basename "$CARPETA")"
  [ -n "${SUDO_USER:-}" ] && chown -R "$SUDO_USER": "$HOME_REAL/evidencia" "$tgz"
  printf '\nListo: %s\n' "$tgz"
}

echo "==> Evidencia $FASE / $AMBITO en $CARPETA"

# =============================================================
case "$AMBITO" in

aws)
  command -v aws >/dev/null || { echo "Ejecutar en CloudShell"; exit 1; }
  export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
  ESTADO="${ESTADO:-$HOME/equipo-2-smapa.env}"
  [ -f "$ESTADO" ] || { echo "No existe $ESTADO (lo crea crear-linea-base.sh)"; exit 1; }
  # shellcheck disable=SC1090
  . "$ESTADO"
  ev instancias aws ec2 describe-instances --instance-ids "$EDGE_ID" "$CORE_ID" --query \
    'Reservations[].Instances[].{Nombre:Tags[?Key==`Name`]|[0].Value,Id:InstanceId,Tipo:InstanceType,Estado:State.Name,IPPrivada:PrivateIpAddress,IPPublica:PublicIpAddress,Subred:SubnetId,SG:SecurityGroups[].GroupName,Rol:IamInstanceProfile.Arn,IMDS:MetadataOptions}'
  ev security-group-edge aws ec2 describe-security-groups --group-ids "$SG_EDGE" \
    --query 'SecurityGroups[0].{Nombre:GroupName,Entrada:IpPermissions,Salida:IpPermissionsEgress}'
  ev security-group-core aws ec2 describe-security-groups --group-ids "$SG_CORE" \
    --query 'SecurityGroups[0].{Nombre:GroupName,Entrada:IpPermissions,Salida:IpPermissionsEgress}'
  ev subredes aws ec2 describe-subnets --subnet-ids "$SUB_PUB" "$SUB_PRIV" \
    --query 'Subnets[].{Nombre:Tags[?Key==`Name`]|[0].Value,CIDR:CidrBlock,Zona:AvailabilityZone,IPPublicaAutomatica:MapPublicIpOnLaunch}'
  ev tablas-de-rutas aws ec2 describe-route-tables --route-table-ids "$RT_PUB" "$RT_PRIV" \
    --query 'RouteTables[].{Nombre:Tags[?Key==`Name`]|[0].Value,Rutas:Routes,Subredes:Associations[].SubnetId}'
  ev nacl aws ec2 describe-network-acls --filters "Name=association.subnet-id,Values=$SUB_PUB,$SUB_PRIV" \
    --query 'NetworkAcls[].{Id:NetworkAclId,PorDefecto:IsDefault,Reglas:Entries}'
  ev discos aws ec2 describe-volumes --filters "Name=attachment.instance-id,Values=$EDGE_ID,$CORE_ID" \
    --query 'Volumes[].{Id:VolumeId,Instancia:Attachments[0].InstanceId,GB:Size,Tipo:VolumeType,Cifrado:Encrypted,Llave:KmsKeyId}'
  ev elastic-ip aws ec2 describe-addresses --allocation-ids "$ALLOC_ID" \
    --query 'Addresses[0].{IP:PublicIp,Instancia:InstanceId}'
  ev origen-destino-edge aws ec2 describe-instance-attribute --instance-id "$EDGE_ID" --attribute sourceDestCheck
  empaquetar ;;

host)
  requiere_root
  instalar_apt lynis
  ev sistema bash -c 'hostnamectl; echo; uname -r; echo; cat /etc/os-release | head -4'
  ev puertos-escuchando ss -tulpn
  ev servicios-activos systemctl list-units --type=service --state=running --no-pager --no-legend
  ev paquetes-instalados bash -c 'dpkg -l | grep -c "^ii"; echo "paquetes instalados (total)"'
  ev sshd-config-efectiva bash -c 'sshd -T 2>/dev/null | grep -Ei "^(port|permitrootlogin|passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|allowusers|maxauthtries|logingracetime|clientaliveinterval|clientalivecountmax|x11forwarding|allowtcpforwarding|authenticationmethods|hostkeyalgorithms|kexalgorithms|ciphers|macs) "'
  ev llaves-autorizadas bash -c 'for f in /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys; do [ -f "$f" ] && { echo "== $f"; awk "{print \$1, \$NF}" "$f"; }; done'
  ev ufw bash -c 'command -v ufw >/dev/null && ufw status verbose || echo "ufw no instalado"'
  ev iptables-docker-user iptables -L DOCKER-USER -v -n --line-numbers
  ev iptables-filtro iptables -S
  ev iptables-nat iptables -t nat -S
  ev fail2ban bash -c 'command -v fail2ban-client >/dev/null && { fail2ban-client status; fail2ban-client status sshd; } || echo "fail2ban no instalado"'
  ev actualizaciones-automaticas bash -c 'dpkg -s unattended-upgrades 2>/dev/null | grep -E "^(Status|Version)"; echo; cat /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null; echo; systemctl is-enabled unattended-upgrades 2>&1'
  ev actualizaciones-pendientes bash -c 'apt-get -s upgrade 2>/dev/null | grep -c "^Inst"; echo "paquetes con actualizacion pendiente"'
  ev imds bash -c 'curl -s -o /dev/null -w "IMDSv1 (sin token): HTTP %{http_code}\n" --max-time 3 http://169.254.169.254/latest/meta-data/; T=$(curl -s -X PUT --max-time 3 -H "X-aws-ec2-metadata-token-ttl-seconds: 60" http://169.254.169.254/latest/api/token); curl -s -o /dev/null -w "IMDSv2 (con token): HTTP %{http_code}\n" --max-time 3 -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/; echo -n "Rol de la instancia: "; curl -s --max-time 3 -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/iam/info | grep -o "instance-profile/[^\"]*" || echo "(sin rol)"'
  ev discos-locales lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,FSTYPE
  ev docker-version docker version --format 'Cliente {{.Client.Version}} / Servidor {{.Server.Version}}'
  ev contenedores docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
  ev seguridad-contenedores bash -c 'printf "%-34s %-10s %-6s %-8s %-18s %-26s %-9s %s\n" CONTENEDOR USUARIO PRIV SOLO_LEC CAP_DROP SECURITY_OPT MEMORIA SOCKET_DOCKER
    for c in $(docker ps -q); do docker inspect --format "{{.Name}}|{{if .Config.User}}{{.Config.User}}{{else}}root*{{end}}|{{.HostConfig.Privileged}}|{{.HostConfig.ReadonlyRootfs}}|{{.HostConfig.CapDrop}}|{{.HostConfig.SecurityOpt}}|{{.HostConfig.Memory}}|{{range .Mounts}}{{if eq .Source \"/var/run/docker.sock\"}}SI{{end}}{{end}}" "$c"; done \
    | while IFS="|" read -r n u p r cd so m s; do printf "%-34s %-10s %-6s %-8s %-18s %-26s %-9s %s\n" "${n#/}" "$u" "$p" "$r" "$cd" "$so" "$m" "${s:-no}"; done
    echo; echo "root* = la imagen no define USER (puede igual bajar privilegios en su entrypoint)"'
  ev redes-docker bash -c 'for n in $(docker network ls --format "{{.Name}}" | grep -v -E "^(bridge|host|none)$"); do docker network inspect --format "{{.Name}} interna={{.Internal}} subred={{range .IPAM.Config}}{{.Subnet}}{{end}}" "$n"; done'
  echo "    Lynis (tarda 1 a 3 minutos)..."
  ev lynis lynis audit system --quick --no-colors
  evsh lynis-resumen 'R=/var/log/lynis-report.dat; grep -m1 "^hardening_index" $R; echo "advertencias=$(grep -c "^warning\[\]" $R)"; echo "sugerencias=$(grep -c "^suggestion\[\]" $R)"; echo; echo "Advertencias:"; grep "^warning\[\]" $R | cut -d"|" -f1,2; echo; echo "Sugerencias (prueba):"; grep "^suggestion\[\]" $R | cut -d"|" -f1 | sort | uniq -c'
  empaquetar ;;

imagenes)
  requiere_root
  TRIVY=$(trivy_bin) || exit 1
  ev trivy-version "$TRIVY" --version
  for img in $(docker ps --format '{{.Image}}' | sort -u); do
    nombre=$(echo "$img" | tr '/:@' '___')
    echo "    Trivy: $img"
    ev "trivy-$nombre" "$TRIVY" image --quiet --scanners vuln --severity HIGH,CRITICAL --no-progress "$img"
  done
  evsh trivy-resumen 'for f in '"$CARPETA"'/*-trivy-*.txt; do case "$f" in *trivy-version*|*trivy-resumen*) continue;; esac
      img=$(sed -n "s/^# Comando:.* --no-progress //p" "$f")
      grep -oE "Total: [0-9]+ \(HIGH: [0-9]+, CRITICAL: [0-9]+\)" "$f" \
        | awk -v img="$img" "{gsub(/[^0-9 ]/,\" \"); t+=\$1; h+=\$2; c+=\$3} END {printf \"%-60s HIGH: %d  CRITICAL: %d\\n\", img, h, c}"
    done'
  empaquetar ;;

interno)
  command -v nmap >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq nmap >/dev/null; }
  echo "    nmap hacia $IP_CORE (todos los puertos TCP, tarda unos minutos)..."
  ev nmap-core-tcp sudo nmap -Pn "$NMAP_SCAN" -sV -p- --open "${NMAP_RAPIDO[@]}" "$IP_CORE"
  ev nmap-core-udp-comunes sudo nmap -Pn -sU --top-ports 20 "$IP_CORE"
  empaquetar ;;

externo)
  [ -n "$DESTINO" ] || { echo "Indica la IP publica o el dominio: $0 $FASE externo <destino>"; exit 1; }
  command -v nmap >/dev/null || { echo "Instala nmap (CloudShell: sudo dnf install -y nmap; Ubuntu: sudo apt install nmap)"; exit 1; }
  echo "    nmap hacia $DESTINO (todos los puertos TCP, tarda unos minutos)..."
  ev nmap-tcp sudo nmap -Pn "$NMAP_SCAN" -sV -p- --open "${NMAP_RAPIDO[@]}" "$DESTINO"
  ev http-cabeceras curl -sS -I --max-time 10 "http://$DESTINO/"
  ev https-cabeceras curl -sS -I --max-time 10 "https://$DESTINO/"
  ev api-health curl -sS -i --max-time 10 -L "http://$DESTINO/api/health"
  ev login-generico curl -sS -i --max-time 10 -L -X POST -H 'Content-Type: application/json' \
    -d '{"email":"prueba@ejemplo.cl","password":"x"}' "http://$DESTINO/api/auth/login"
  ev version-servidor bash -c "curl -sS -I --max-time 10 -L http://$DESTINO/ | grep -iE '^(server|x-powered-by):' || echo 'No revela Server ni X-Powered-By'"
  command -v dig >/dev/null || command -v host >/dev/null || { echo "testssl.sh necesita dig (CloudShell: sudo dnf install -y bind-utils)"; exit 1; }
  TESTSSL=$(testssl_bin) || exit 1
  echo "    testssl.sh (tarda unos minutos)..."
  ev testssl "$TESTSSL" --quiet --color 0 --warnings off "$DESTINO"
  empaquetar ;;

gitleaks)
  git rev-parse --git-dir >/dev/null 2>&1 || { echo "Ejecutar en la raiz del repositorio"; exit 1; }
  GITLEAKS=$(gitleaks_bin) || exit 1
  ev gitleaks-version "$GITLEAKS" version
  ev historial bash -c 'echo "Commits revisados: $(git rev-list --all --count)"; git log -1 --format="Ultimo commit: %h %ad %s" --date=iso'
  ev gitleaks "$GITLEAKS" git --redact --no-banner --no-color -v .
  empaquetar ;;

cripto)
  [ -f scripts/ops/comun.sh ] || { echo "Ejecutar en la raiz del repositorio (/opt/smapa)"; exit 1; }
  if [ -f compose.core.yml ] && [ -n "$(docker compose -f compose.core.yml ps -q mysql 2>/dev/null)" ]; then
    evsh tls-aplicacion-mysql 'source scripts/ops/comun.sh; for s in auth-clientes reclamos lecturas; do printf "%-14s " "$s:"; tls_app_mysql "$s"; done'
    evsh sin-tls-rechazado 'docker compose -f compose.core.yml exec -T auth-clientes php -r '"'"'try { new PDO("mysql:host=".getenv("DB_HOST"), getenv("DB_USERNAME"), getenv("DB_PASSWORD")); echo "CONECTO SIN TLS (no deberia)\n"; } catch (Throwable $e) { echo "Rechazado sin TLS: ", $e->getMessage(), "\n"; }'"'"''
    evsh usuarios-mysql-ssl 'docker compose -f compose.core.yml exec -T mysql sh -c '"'"'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -e "SELECT user, host, ssl_type FROM mysql.user WHERE user NOT LIKE \"mysql.%\" ORDER BY user; SHOW GLOBAL VARIABLES LIKE \"tls_version\"; SHOW GLOBAL STATUS LIKE \"Ssl_server_not_after\""'"'"''
    evsh certificado-mysql 'openssl x509 -in secrets/mysql-tls/server-cert.pem -noout -subject -issuer -dates -ext subjectAltName; openssl verify -CAfile secrets/mysql-tls/ca.pem secrets/mysql-tls/server-cert.pem'
    evsh replica-tls 'docker compose -f compose.core.yml exec -T mysql-replica sh -c '"'"'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot -e "SHOW REPLICA STATUS\G"'"'"' | grep -E "Source_Host|Source_SSL_Allowed|Replica_IO_Running|Replica_SQL_Running:|Seconds_Behind"'
    NODO=core
  else
    NODO=edge
  fi
  evsh secretos-parameter-store "./scripts/ops/secretos.sh comprobar $NODO"
  evsh permisos-secretos 'stat -c "%a %U:%G %n" .env secrets secrets/* secrets/*/* 2>/dev/null'
  empaquetar ;;

*) sed -n '2,43p' "$0"; exit 1 ;;
esac

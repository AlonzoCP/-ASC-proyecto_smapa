#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Parte C: HTTPS con Let's Encrypt en EC2-Edge
#
#   sudo ./infrastructure/proxy/habilitar-https.sh <dominio> <correo>
#   ej: sudo ./infrastructure/proxy/habilitar-https.sh smapa-equipo2.duckdns.org cvidal22@alumnos.utalca.cl
#
# 1. Comprueba que el dominio apunta a la Elastic IP de esta instancia.
# 2. Pide el certificado con certbot (desafio HTTP-01, modo webroot: el
#    gateway sirve /.well-known/acme-challenge/ desde secrets/acme).
# 3. Instala el gancho de renovacion: cada vez que certbot renueva, copia
#    el certificado a secrets/tls/ (solo lectura para el usuario nginx del
#    contenedor), comprueba la configuracion y recarga Nginx sin cortar.
# 4. Activa el servidor HTTPS y la redireccion 80 -> 443.
# 5. Prueba la renovacion (certbot renew --dry-run). certbot.timer la
#    ejecuta sola dos veces al dia.
# =============================================================
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Ejecutar con sudo"; exit 1; }
DOMINIO="${1:?Uso: sudo $0 <dominio> <correo>}"
CORREO="${2:?Uso: sudo $0 <dominio> <correo>}"
REPO=/opt/smapa
ACME="$REPO/secrets/acme"
TLS="$REPO/secrets/tls"
UID_NGINX=101       # usuario nginx de la imagen nginx:alpine
paso() { printf '\n==> %s\n' "$*"; }

paso "1. DNS: $DOMINIO debe apuntar a esta instancia"
T=$(curl -s -X PUT -H "X-aws-ec2-metadata-token-ttl-seconds: 60" http://169.254.169.254/latest/api/token)
IP_PUBLICA=$(curl -s -H "X-aws-ec2-metadata-token: $T" http://169.254.169.254/latest/meta-data/public-ipv4)
IP_DNS=$(getent ahostsv4 "$DOMINIO" | awk 'NR==1{print $1}')
echo "    IP publica: $IP_PUBLICA | $DOMINIO resuelve a: ${IP_DNS:-(nada)}"
[ "$IP_DNS" = "$IP_PUBLICA" ] || { echo "    El dominio no apunta a $IP_PUBLICA. Corrigelo en duckdns.org y espera 1 minuto."; exit 1; }

paso "2. Gateway con las carpetas del certificado"
mkdir -p "$ACME" "$TLS"
chmod 755 "$ACME" "$TLS"
cd "$REPO"
sudo -u ubuntu docker compose -f compose.edge.yml up -d --build gateway
for _ in $(seq 1 30); do
  [ "$(docker inspect -f '{{.State.Health.Status}}' smapa-edge-gateway-1 2>/dev/null)" = healthy ] && break; sleep 2
done
echo "    gateway: $(docker inspect -f '{{.State.Health.Status}}' smapa-edge-gateway-1)"

paso "3. Certificado de Let's Encrypt"
command -v certbot > /dev/null || { apt-get update -qq; DEBIAN_FRONTEND=noninteractive apt-get install -y -qq certbot > /dev/null; }
certbot certonly --webroot -w "$ACME" -d "$DOMINIO" \
  --email "$CORREO" --agree-tos --no-eff-email --non-interactive --keep-until-expiring

paso "4. Gancho de renovacion y activacion de HTTPS"
GANCHO=/etc/letsencrypt/renewal-hooks/deploy/smapa-gateway.sh
cat > "$GANCHO" <<EOF
#!/bin/bash
# SMAPA: tras emitir o renovar el certificado, lo entrega al gateway y recarga Nginx
set -euo pipefail
VIVO=/etc/letsencrypt/live/$DOMINIO
install -m 0444 -o $UID_NGINX -g $UID_NGINX "\$VIVO/fullchain.pem" $TLS/fullchain.pem
install -m 0400 -o $UID_NGINX -g $UID_NGINX "\$VIVO/privkey.pem"   $TLS/privkey.pem
sed "s/__DOMINIO__/$DOMINIO/g" $REPO/infrastructure/proxy/https.conf.plantilla > $TLS/https.conf
echo 'set \$smapa_destino $DOMINIO;' > $TLS/destino.conf
chmod 0444 $TLS/https.conf $TLS/destino.conf
if docker exec smapa-edge-gateway-1 nginx -t -q; then
  docker exec smapa-edge-gateway-1 nginx -s reload
  logger -t smapa-https "Certificado de $DOMINIO entregado al gateway y Nginx recargado"
else
  logger -t smapa-https "ERROR: nginx -t fallo; se retira https.conf para no dejar el gateway caido"
  rm -f $TLS/https.conf $TLS/destino.conf
  exit 1
fi
EOF
chmod 755 "$GANCHO"
"$GANCHO"
echo "    Certificado instalado y HTTPS activo."
ls -l "$TLS" | sed 's/^/    /'

paso "5. Renovacion automatica"
systemctl enable --now certbot.timer > /dev/null 2>&1 || true
systemctl list-timers certbot.timer --no-pager | sed 's/^/    /'
certbot renew --dry-run 2>&1 | grep -E "Congratulations|succeeded|failed|error" | sed 's/^/    /'

paso "Comprobacion"
sleep 2
echo -n "    http://$DOMINIO  -> "; curl -s -o /dev/null -w "%{http_code} %{redirect_url}\n" "http://$DOMINIO/"
echo -n "    https://$DOMINIO -> "; curl -s -o /dev/null -w "%{http_code}\n" "https://$DOMINIO/"
echo | openssl s_client -connect "$DOMINIO:443" -servername "$DOMINIO" 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates | sed 's/^/    /'

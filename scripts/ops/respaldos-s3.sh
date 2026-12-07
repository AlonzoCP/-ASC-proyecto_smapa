#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Parte C: respaldos en Amazon S3 (EC2-Core)
#
# La segunda ubicacion de los respaldos deja de ser una carpeta local y
# pasa a ser el bucket equipo-2-smapa-respaldos-<cuenta>:
#   - cifrado en reposo con la llave KMS del equipo (cifrado por defecto
#     del bucket; la politica rechaza cualquier otro cifrado);
#   - en transito con TLS (la politica rechaza conexiones sin TLS);
#   - versionado (un respaldo sobrescrito o borrado se recupera);
#   - credenciales: el rol de la instancia (IMDSv2), sin llaves en archivos.
#     El rol puede subir y leer, pero NO borrar.
#
#   sudo ./scripts/ops/respaldos-s3.sh instalar           AWS CLI + subida cada hora (systemd)
#   sudo ./scripts/ops/respaldos-s3.sh subir              sube ahora lo que falte
#   sudo ./scripts/ops/respaldos-s3.sh listar             contenido del bucket
#   sudo ./scripts/ops/respaldos-s3.sh restaurar-prueba   descarga el ultimo respaldo
#        completo DESDE S3, verifica su SHA-256 y lo restaura en un MySQL
#        temporal (no toca produccion); compara los conteos con produccion
# =============================================================
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Ejecutar con sudo"; exit 1; }
REPO=/opt/smapa
ORIGEN="$REPO/backups"           # BACKUP_HOST_DIR: copia que deja el contenedor backup
export PATH="$PATH:/snap/bin"
paso() { printf '\n==> %s\n' "$*"; }

cuenta() {
  local t
  t=$(curl -s -X PUT -H "X-aws-ec2-metadata-token-ttl-seconds: 60" http://169.254.169.254/latest/api/token)
  curl -s -H "X-aws-ec2-metadata-token: $t" http://169.254.169.254/latest/dynamic/instance-identity/document \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["accountId"])'
}
BUCKET="${BUCKET:-equipo-2-smapa-respaldos-$(cuenta)}"
DESTINO="s3://$BUCKET/core"
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1

instalar() {
  paso "AWS CLI"
  command -v aws > /dev/null || snap install aws-cli --classic
  aws --version
  paso "Identidad (debe ser el rol de la instancia, sin llaves en archivos)"
  aws sts get-caller-identity --query Arn --output text
  paso "Subida automatica cada hora (systemd)"
  cat > /etc/systemd/system/smapa-respaldos-s3.service <<EOF
[Unit]
Description=SMAPA - copia los respaldos a S3 (cifrado KMS, TLS, versionado)
After=network-online.target docker.service
[Service]
Type=oneshot
ExecStart=$REPO/scripts/ops/respaldos-s3.sh subir
EOF
  cat > /etc/systemd/system/smapa-respaldos-s3.timer <<'EOF'
[Unit]
Description=SMAPA - respaldos a S3 cada hora (minuto 50, despues del ciclo del contenedor backup)
[Timer]
OnCalendar=*-*-* *:50:00
Persistent=true
[Install]
WantedBy=timers.target
EOF
  systemctl daemon-reload
  systemctl enable --now smapa-respaldos-s3.timer
  systemctl list-timers smapa-respaldos-s3.timer --no-pager
  subir
}

subir() {
  paso "Subiendo $ORIGEN -> $DESTINO"
  [ -d "$ORIGEN/completos" ] || { echo "No hay respaldos en $ORIGEN (el contenedor backup aun no termina su primer ciclo)"; exit 1; }
  # Sin --sse: se aplica el cifrado por defecto del bucket (SSE-KMS con la llave del equipo)
  aws s3 sync "$ORIGEN/completos" "$DESTINO/completos" --only-show-errors
  aws s3 sync "$ORIGEN/binlogs"   "$DESTINO/binlogs"   --only-show-errors
  logger -t smapa-respaldos-s3 "Respaldos sincronizados con $DESTINO"
  echo "    Listo: $(aws s3 ls "$DESTINO/" --recursive | wc -l) archivos en el bucket."
}

listar() {
  aws s3 ls "$DESTINO/" --recursive --human-readable --summarize
}

restaurar_prueba() {
  local ultimo nombre conteo_prod conteo_s3 root_pw
  # Globales (no "local"): el trap de salida las usa cuando la funcion ya termino
  TMP_RESTORE=$(mktemp -d); CT_RESTORE="smapa-restore-prueba-$$"
  local tmp="$TMP_RESTORE" ct="$CT_RESTORE"
  trap 'docker rm -f "$CT_RESTORE" > /dev/null 2>&1 || true; rm -rf "$TMP_RESTORE"' EXIT

  paso "1. Ultimo respaldo completo en S3"
  ultimo=$(aws s3 ls "$DESTINO/completos/" | awk '$4 ~ /\.sql\.gz$/ {print $4}' | sort | tail -1)
  [ -n "$ultimo" ] || { echo "No hay respaldos completos en $DESTINO/completos/"; exit 1; }
  echo "    $ultimo"
  aws s3api head-object --bucket "$BUCKET" --key "core/completos/$ultimo" \
    --query '{Cifrado:ServerSideEncryption,Llave:SSEKMSKeyId,Version:VersionId,Tamano:ContentLength}'

  paso "2. Descarga desde S3 (por TLS) y verificacion SHA-256"
  aws s3 cp "$DESTINO/completos/$ultimo" "$tmp/" --only-show-errors
  aws s3 cp "$DESTINO/completos/$ultimo.sha256" "$tmp/" --only-show-errors
  ( cd "$tmp" && sha256sum -c "$ultimo.sha256" )

  paso "3. Restauracion en un MySQL temporal (produccion no se toca)"
  root_pw=$(openssl rand -hex 16)
  docker run -d --name "$ct" --network none --tmpfs /var/lib/mysql:rw,size=2g \
    -e MYSQL_ROOT_PASSWORD="$root_pw" -e MYSQL_DATABASE=smapa mysql:8.0.40 > /dev/null
  for _ in $(seq 1 60); do
    docker exec -e MYSQL_PWD="$root_pw" "$ct" mysql -uroot -e 'SELECT 1' smapa > /dev/null 2>&1 && break; sleep 2
  done
  nombre="$ultimo"
  gunzip -c "$tmp/$nombre" | docker exec -i -e MYSQL_PWD="$root_pw" "$ct" mysql -uroot smapa
  echo "    Respaldo importado."

  paso "4. Conteos: restaurado desde S3 vs produccion"
  consulta="SELECT 'clientes',COUNT(*) FROM clientes UNION ALL SELECT 'cuentas',COUNT(*) FROM cuentas UNION ALL SELECT 'lecturas',COUNT(*) FROM lecturas UNION ALL SELECT 'facturas',COUNT(*) FROM facturas UNION ALL SELECT 'tickets',COUNT(*) FROM tickets UNION ALL SELECT 'usuarios',COUNT(*) FROM users"
  conteo_s3=$(docker exec -e MYSQL_PWD="$root_pw" "$ct" mysql -uroot -N smapa -e "$consulta")
  conteo_prod=$(cd "$REPO" && docker compose -f compose.core.yml exec -T backup contar.sh 2>/dev/null || echo "(no disponible)")
  paste <(echo "$conteo_s3") <(echo "$conteo_prod") | awk 'BEGIN{printf "    %-10s %10s %12s\n","tabla","desde S3","produccion"} {printf "    %-10s %10s %12s\n",$1,$2,$4}'
  echo "    (produccion puede tener filas creadas despues del ultimo respaldo completo;"
  echo "     esas estan en los binlogs, tambien copiados a S3)"
}

case "${1:-}" in
  instalar) instalar ;;
  subir) subir ;;
  listar)
    EVID="/home/ubuntu/evidencia/despues/s3"; mkdir -p "$EVID"
    { echo "# Fecha:   $(date -Is)"; echo "# Equipo:  $(hostname -s)"; echo "# Comando: $0 listar"; echo
      listar; } 2>&1 | tee "$EVID/02-contenido-del-bucket.txt"
    chown -R ubuntu: /home/ubuntu/evidencia ;;
  restaurar-prueba)
    # Deja la evidencia (fecha, comando y salida) junto al resto del "despues"
    EVID="/home/ubuntu/evidencia/despues/s3"; mkdir -p "$EVID"
    { echo "# Fecha:   $(date -Is)"; echo "# Equipo:  $(hostname -s)"; echo "# Comando: $0 restaurar-prueba"; echo
      restaurar_prueba; } 2>&1 | tee "$EVID/01-restauracion-desde-s3.txt"
    chown -R ubuntu: /home/ubuntu/evidencia ;;
  *) sed -n '2,22p' "$0"; exit 1 ;;
esac

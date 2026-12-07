#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2 - Partes A y D (lado AWS)
# Se ejecuta en CloudShell DESPUES de capturar la evidencia "antes".
#
#   ORIGEN_SSH=<tu-ip>/32 ./endurecer-aws.sh red        Security Groups
#   ./endurecer-aws.sh instancias                       IMDSv2 + rol de instancia
#   ./endurecer-aws.sh discos core|edge                 cifra el disco con KMS
#   ./endurecer-aws.sh limpiar-discos                   borra discos y snapshots viejos
#
# red: Security Groups encadenados, negar por defecto, entrada Y salida
#   SG-Edge  entrada: 80/443 desde Internet; 22 solo desde ORIGEN_SSH;
#                     80/443 y 3100 (Loki) desde SG-Core
#            salida:  80/443 a Internet; hacia SG-Core solo 22 y los puertos
#                     publicados (9001-9006, 8000, 9104, 9105, 12345)
#   SG-Core  entrada: 22 y los puertos publicados, solo desde SG-Edge
#            salida:  80/443 a Internet (por el NAT de Edge) y 3100 a SG-Edge
#   (DNS y NTP de AWS, 169.254.169.253 y .123, no pasan por los Security Groups)
#   Para cambiar la IP de SSH (por ejemplo, en la sala de la defensa), se
#   vuelve a ejecutar "red" con otro ORIGEN_SSH. Admite varias separadas por coma.
#
# instancias: IMDSv2 obligatorio (sin token, el servicio de metadatos no
#   responde). Hop limit 1 en Edge y 2 en Core: en Core el contenedor de
#   respaldos usa el rol para subir a S3. Asocia equipo-2-smapa-ec2.
#
# discos: detiene la instancia, toma un snapshot del disco raiz, crea un
#   disco nuevo CIFRADO con la llave alias/equipo-2-smapa y lo reemplaza.
#   Conserva la IP privada, la Elastic IP y los datos. Unos 10 a 15 minutos.
#   El disco viejo y el snapshot quedan hasta "limpiar-discos".
# =============================================================
set -euo pipefail
export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
ESTADO="${ESTADO:-$HOME/equipo-2-smapa.env}"
[ -f "$ESTADO" ] || { echo "No existe $ESTADO (lo crea crear-linea-base.sh)"; exit 1; }
# shellcheck disable=SC1090
. "$ESTADO"
P=equipo-2-smapa
ALIAS_KMS="alias/$P"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
paso() { printf '\n==> %s\n' "$*"; }
guardar() { sed -i "/^$1=/d" "$ESTADO"; echo "$1=$2" >> "$ESTADO"; }
etiquetas() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2},{Key=Proyecto,Value=SMAPA},{Key=Equipo,Value=equipo2}]"; }

# Quita TODAS las reglas de un sentido (ingress|egress) de un Security Group
vaciar() {
  local sg="$1" sentido="$2" campo=IpPermissions
  [ "$sentido" = egress ] && campo=IpPermissionsEgress
  aws ec2 describe-security-groups --group-ids "$sg" --query "SecurityGroups[0].$campo" > "$TMP/r.json"
  if [ "$(python3 -c 'import json,sys; print(len(json.load(open(sys.argv[1]))))' "$TMP/r.json")" != 0 ]; then
    aws ec2 "revoke-security-group-$sentido" --group-id "$sg" --ip-permissions "file://$TMP/r.json" > /dev/null
  fi
}
# regla <sg> <ingress|egress> <puerto|desde-hasta> <origen: CIDR o sg-...> <descripcion>
regla() {
  local sg="$1" sentido="$2" puertos="$3" otro="$4" desc="$5"
  python3 - "$puertos" "$otro" "$desc" > "$TMP/p.json" <<'PY'
import json, sys
puertos, otro, desc = sys.argv[1:4]
desde, _, hasta = puertos.partition("-")
r = {"IpProtocol": "tcp", "FromPort": int(desde), "ToPort": int(hasta or desde)}
if otro.startswith("sg-"):
    r["UserIdGroupPairs"] = [{"GroupId": otro, "Description": desc}]
else:
    r["IpRanges"] = [{"CidrIp": otro, "Description": desc}]
print(json.dumps([r]))
PY
  aws ec2 "authorize-security-group-$sentido" --group-id "$sg" --ip-permissions "file://$TMP/p.json" > /dev/null
  printf '    %-7s %-7s %-10s %-20s %s\n' "$sentido" "$(nombre_sg "$sg")" "$puertos" "$otro" "$desc"
}
nombre_sg() { [ "$1" = "$SG_EDGE" ] && echo SG-Edge || echo SG-Core; }
PUERTOS_CORE=(9001-9006 8000 9104 9105 12345)

# -------------------------------------------------------------
paso_red() {
  : "${ORIGEN_SSH:?Indica tu IP publica: ORIGEN_SSH=200.1.2.3/32 $0 red  (la ves en https://checkip.amazonaws.com)}"
  paso "Security Groups encadenados (SSH solo desde $ORIGEN_SSH)"
  for sg in "$SG_EDGE" "$SG_CORE"; do vaciar "$sg" ingress; vaciar "$sg" egress; done
  # --- SG-Edge ---
  regla "$SG_EDGE" ingress 80  0.0.0.0/0 "HTTP publico (redirige a HTTPS)"
  regla "$SG_EDGE" ingress 443 0.0.0.0/0 "HTTPS publico"
  IFS=',' read -r -a ORIGENES <<< "$ORIGEN_SSH"
  for o in "${ORIGENES[@]}"; do regla "$SG_EDGE" ingress 22 "$o" "SSH administracion"; done
  regla "$SG_EDGE" ingress 80   "$SG_CORE" "NAT: Core sale a Internet (HTTP)"
  regla "$SG_EDGE" ingress 443  "$SG_CORE" "NAT: Core sale a Internet (HTTPS)"
  regla "$SG_EDGE" ingress 3100 "$SG_CORE" "Logs de Core hacia Loki"
  regla "$SG_EDGE" egress 80  0.0.0.0/0 "Paquetes - imagenes - Lets Encrypt - NAT"
  regla "$SG_EDGE" egress 443 0.0.0.0/0 "Paquetes - imagenes - S3 - Telegram - NAT"
  regla "$SG_EDGE" egress 22 "$SG_CORE" "Bastion hacia Core"
  for p in "${PUERTOS_CORE[@]}"; do regla "$SG_EDGE" egress "$p" "$SG_CORE" "Gateway y monitoreo hacia Core"; done
  # --- SG-Core ---
  regla "$SG_CORE" ingress 22 "$SG_EDGE" "SSH solo desde el bastion"
  for p in "${PUERTOS_CORE[@]}"; do regla "$SG_CORE" ingress "$p" "$SG_EDGE" "Solo desde Edge"; done
  regla "$SG_CORE" egress 80   0.0.0.0/0 "Salida por el NAT de Edge (HTTP)"
  regla "$SG_CORE" egress 443  0.0.0.0/0 "Salida por el NAT de Edge (HTTPS y S3)"
  regla "$SG_CORE" egress 3100 "$SG_EDGE" "Logs hacia Loki"
}

# -------------------------------------------------------------
paso_instancias() {
  paso "IMDSv2 obligatorio"
  aws ec2 modify-instance-metadata-options --instance-id "$EDGE_ID" \
    --http-tokens required --http-put-response-hop-limit 1 --http-endpoint enabled > /dev/null
  aws ec2 modify-instance-metadata-options --instance-id "$CORE_ID" \
    --http-tokens required --http-put-response-hop-limit 2 --http-endpoint enabled > /dev/null
  echo "    Edge: tokens obligatorios, hop limit 1 | Core: tokens obligatorios, hop limit 2"
  paso "Rol de instancia equipo-2-smapa-ec2"
  for id in "$EDGE_ID" "$CORE_ID"; do
    actual=$(aws ec2 describe-iam-instance-profile-associations --filters "Name=instance-id,Values=$id" \
      --query 'IamInstanceProfileAssociations[?State==`associated`].IamInstanceProfile.Arn' --output text)
    if [ -n "$actual" ]; then echo "    $id ya tiene rol: $actual"; continue; fi
    aws ec2 associate-iam-instance-profile --instance-id "$id" --iam-instance-profile Name="$P-ec2" > /dev/null
    echo "    $id: rol asociado"
  done
}

# -------------------------------------------------------------
paso_discos() {
  local nodo="${1:-}" id
  case "$nodo" in core) id="$CORE_ID" ;; edge) id="$EDGE_ID" ;; *) echo "Uso: $0 discos core|edge"; exit 1 ;; esac
  local kms; kms=$(aws kms describe-key --key-id "$ALIAS_KMS" --query KeyMetadata.Arn --output text)
  local raiz dev vol az cifrado
  raiz=$(aws ec2 describe-instances --instance-ids "$id" --query 'Reservations[0].Instances[0].RootDeviceName' --output text)
  vol=$(aws ec2 describe-instances --instance-ids "$id" \
    --query "Reservations[0].Instances[0].BlockDeviceMappings[?DeviceName=='$raiz'].Ebs.VolumeId" --output text)
  read -r az cifrado < <(aws ec2 describe-volumes --volume-ids "$vol" --query 'Volumes[0].[AvailabilityZone,Encrypted]' --output text)
  [ "$cifrado" = "True" ] && { echo "    El disco de $nodo ($vol) ya esta cifrado."; return; }
  dev="$raiz"
  paso "Cifrar el disco de $nodo ($vol, $az) con $ALIAS_KMS"
  echo "    Deteniendo $id ..."; aws ec2 stop-instances --instance-ids "$id" > /dev/null
  aws ec2 wait instance-stopped --instance-ids "$id"
  local snap
  snap=$(aws ec2 create-snapshot --volume-id "$vol" --description "$P: $nodo antes de cifrar" \
    --tag-specifications "$(etiquetas snapshot "$P-$nodo-sin-cifrar")" --query SnapshotId --output text)
  echo "    Snapshot $snap (tarda varios minutos) ..."
  until aws ec2 wait snapshot-completed --snapshot-ids "$snap" 2>/dev/null; do sleep 15; done
  local nuevo
  nuevo=$(aws ec2 create-volume --snapshot-id "$snap" --availability-zone "$az" --volume-type gp3 \
    --encrypted --kms-key-id "$kms" \
    --tag-specifications "$(etiquetas volume "$P-$nodo-disco-cifrado")" --query VolumeId --output text)
  aws ec2 wait volume-available --volume-ids "$nuevo"
  echo "    Disco cifrado $nuevo creado. Reemplazando ..."
  aws ec2 detach-volume --volume-id "$vol" > /dev/null
  aws ec2 wait volume-available --volume-ids "$vol"
  aws ec2 attach-volume --volume-id "$nuevo" --instance-id "$id" --device "$dev" > /dev/null
  aws ec2 wait volume-in-use --volume-ids "$nuevo"
  aws ec2 modify-instance-attribute --instance-id "$id" \
    --block-device-mappings "[{\"DeviceName\":\"$dev\",\"Ebs\":{\"DeleteOnTermination\":true}}]"
  aws ec2 start-instances --instance-ids "$id" > /dev/null
  aws ec2 wait instance-running --instance-ids "$id"
  guardar "VIEJO_DISCO_${nodo^^}" "$vol"
  guardar "VIEJO_SNAP_${nodo^^}" "$snap"
  echo "    Listo: $nodo arranco con el disco cifrado $nuevo. Los contenedores se levantan solos en 1 a 3 minutos."
  echo "    Disco viejo $vol y snapshot $snap: borrarlos con '$0 limpiar-discos' cuando todo funcione."
}

paso_limpiar() {
  paso "Borrar discos y snapshots sin cifrar"
  for n in EDGE CORE; do
    v="VIEJO_DISCO_$n"; s="VIEJO_SNAP_$n"
    [ -n "${!v:-}" ] && aws ec2 delete-volume --volume-id "${!v}" && echo "    disco ${!v} borrado" && sed -i "/^$v=/d" "$ESTADO"
    [ -n "${!s:-}" ] && aws ec2 delete-snapshot --snapshot-id "${!s}" && echo "    snapshot ${!s} borrado" && sed -i "/^$s=/d" "$ESTADO"
  done
}

case "${1:-}" in
  red) paso_red ;;
  instancias) paso_instancias ;;
  discos) paso_discos "${2:-}" ;;
  limpiar-discos) paso_limpiar ;;
  *) sed -n '2,33p' "$0"; exit 1 ;;
esac

#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2
# Crea la LINEA BASE en AWS ("antes"): la solucion de la Unidad 2
# sin el hardening de la Unidad 3.
#
#   VPC por defecto de la cuenta (172.31.0.0/16), por indicacion del
#   profesor: la cuenta compartida llego al maximo de 5 VPC en us-east-1.
#   Dentro de ella se crean subredes y tablas de rutas PROPIAS:
#   ├── subred publica  172.31.100.0/24 -> EC2-Edge (172.31.100.10, Elastic IP, NAT)
#   └── subred privada  172.31.101.0/24 -> EC2-Core (172.31.101.10, sin IP publica)
#   Las subredes por defecto (172.31.0.0/20 ... 172.31.80.0/20) son de
#   todos los equipos y no se tocan.
#
# Los Security Groups son PERMISIVOS A PROPOSITO: este estado se mide
# con nmap y Lynis y despues se endurece.
#
# Se ejecuta en CloudShell (us-east-1, unica region permitida por la
# politica SoloVirginia de la cuenta). La cuenta no permite CloudFormation,
# por eso la infraestructura se crea con este script de AWS CLI.
#
# Uso:
#   ./crear-linea-base.sh
# Variables opcionales:
#   LLAVE=equipo-2-smapa-cristobal   par de llaves importado en EC2
#   CLAVE_COMPANERO='ssh-ed25519 AAAA... alonso-smapa'
#   ORIGEN_SSH=0.0.0.0/0             origen permitido para SSH (linea base)
#   TIPO_EDGE=t3.medium  TIPO_CORE=t3.large  RAMA=unidad-3
#
# Guarda los identificadores en ~/equipo-2-smapa.env (lo usan
# borrar-todo.sh y los pasos siguientes).
# =============================================================
set -euo pipefail

export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
P=equipo-2-smapa
ESTADO="${ESTADO:-$HOME/equipo-2-smapa.env}"
LLAVE="${LLAVE:-equipo-2-smapa-cristobal}"
CLAVE_COMPANERO="${CLAVE_COMPANERO:-}"
ORIGEN_SSH="${ORIGEN_SSH:-0.0.0.0/0}"
TIPO_EDGE="${TIPO_EDGE:-t3.medium}"
TIPO_CORE="${TIPO_CORE:-t3.large}"
RAMA="${RAMA:-unidad-3}"

paso() { printf '\n==> %s\n' "$*"; }
guardar() { echo "$1=$2" >> "$ESTADO"; printf '    %s=%s\n' "$1" "$2"; }
etiquetas() {  # etiquetas <tipo-de-recurso> <nombre>
  echo "ResourceType=$1,Tags=[{Key=Name,Value=$2},{Key=Proyecto,Value=SMAPA},{Key=Equipo,Value=equipo2}]"
}

if [ -s "$ESTADO" ]; then
  echo "Ya existe $ESTADO: la infraestructura ya fue creada (o quedo a medias)."
  echo "Para empezar de cero, ejecuta primero ./borrar-todo.sh"
  exit 1
fi
echo "# SMAPA equipo 2 - creado el $(date -Is)" > "$ESTADO"

# -------------------------------------------------------------
paso "Comprobaciones previas"
aws ec2 describe-key-pairs --key-names "$LLAVE" --query 'KeyPairs[0].KeyName' --output text
AMI=$(aws ec2 describe-images --owners 099720109477 \
  --filters 'Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*' 'Name=state,Values=available' \
  --query 'sort_by(Images,&CreationDate)[-1].ImageId' --output text)
guardar AMI "$AMI"
# Una zona donde existan los tipos t3 (no todas las zonas de us-east-1 los tienen)
AZ=$(aws ec2 describe-instance-type-offerings --location-type availability-zone \
  --filters "Name=instance-type,Values=$TIPO_CORE" \
  --query 'sort_by(InstanceTypeOfferings,&Location)[0].Location' --output text)
guardar AZ "$AZ"

# -------------------------------------------------------------
paso "VPC por defecto y subredes propias"
# No se crea una VPC: se usa la por defecto (indicacion del profesor) y su
# Internet Gateway. NUNCA se borran: borrar-todo.sh solo elimina lo propio.
VPC_ID=$(aws ec2 describe-vpcs --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text)
[ -n "$VPC_ID" ] && [ "$VPC_ID" != "None" ] || { echo "No hay VPC por defecto en us-east-1"; exit 1; }
guardar VPC_ID "$VPC_ID"
IGW_ID=$(aws ec2 describe-internet-gateways --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
  --query 'InternetGateways[0].InternetGatewayId' --output text)
guardar IGW_ID "$IGW_ID"
# Las subredes propias no deben chocar con ninguna existente
for cidr in 172.31.100.0/24 172.31.101.0/24; do
  if [ -n "$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" "Name=cidr-block,Values=$cidr" --query 'Subnets[].SubnetId' --output text)" ]; then
    echo "La subred $cidr ya existe en la VPC por defecto: elige otro rango."; exit 1
  fi
done

SUB_PUB=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 172.31.100.0/24 --availability-zone "$AZ" \
  --tag-specifications "$(etiquetas subnet $P-subred-publica)" --query Subnet.SubnetId --output text)
guardar SUB_PUB "$SUB_PUB"
SUB_PRIV=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block 172.31.101.0/24 --availability-zone "$AZ" \
  --tag-specifications "$(etiquetas subnet $P-subred-privada)" --query Subnet.SubnetId --output text)
guardar SUB_PRIV "$SUB_PRIV"

# -------------------------------------------------------------
paso "Tablas de rutas"
RT_PUB=$(aws ec2 create-route-table --vpc-id "$VPC_ID" \
  --tag-specifications "$(etiquetas route-table $P-rutas-publica)" --query RouteTable.RouteTableId --output text)
guardar RT_PUB "$RT_PUB"
aws ec2 create-route --route-table-id "$RT_PUB" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" > /dev/null
aws ec2 associate-route-table --route-table-id "$RT_PUB" --subnet-id "$SUB_PUB" > /dev/null

RT_PRIV=$(aws ec2 create-route-table --vpc-id "$VPC_ID" \
  --tag-specifications "$(etiquetas route-table $P-rutas-privada)" --query RouteTable.RouteTableId --output text)
guardar RT_PRIV "$RT_PRIV"
aws ec2 associate-route-table --route-table-id "$RT_PRIV" --subnet-id "$SUB_PRIV" > /dev/null
# La ruta 0.0.0.0/0 de la subred privada se agrega despues, hacia EC2-Edge (NAT).

# -------------------------------------------------------------
paso "Security Groups de la linea base (permisivos a proposito)"
SG_EDGE=$(aws ec2 create-security-group --vpc-id "$VPC_ID" --group-name $P-sg-edge \
  --description "SMAPA linea base - Edge" \
  --tag-specifications "$(etiquetas security-group $P-sg-edge)" --query GroupId --output text)
guardar SG_EDGE "$SG_EDGE"
aws ec2 authorize-security-group-ingress --group-id "$SG_EDGE" --ip-permissions \
  "IpProtocol=tcp,FromPort=22,ToPort=22,IpRanges=[{CidrIp=$ORIGEN_SSH,Description=SSH-linea-base}]" \
  "IpProtocol=tcp,FromPort=80,ToPort=80,IpRanges=[{CidrIp=0.0.0.0/0,Description=HTTP}]" \
  "IpProtocol=-1,IpRanges=[{CidrIp=172.31.100.0/23,Description=Todo-desde-las-subredes-del-equipo-incluye-NAT}]" > /dev/null

SG_CORE=$(aws ec2 create-security-group --vpc-id "$VPC_ID" --group-name $P-sg-core \
  --description "SMAPA linea base - Core" \
  --tag-specifications "$(etiquetas security-group $P-sg-core)" --query GroupId --output text)
guardar SG_CORE "$SG_CORE"
aws ec2 authorize-security-group-ingress --group-id "$SG_CORE" --ip-permissions \
  "IpProtocol=-1,IpRanges=[{CidrIp=172.31.100.0/23,Description=Todo-desde-las-subredes-del-equipo}]" > /dev/null

# -------------------------------------------------------------
# Scripts de arranque (user data)
# -------------------------------------------------------------
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/comun.sh" <<'EOF'
# --- Llave publica del Integrante 2 (si se entrego) ---
CLAVE='__CLAVE__'
if [ -n "$CLAVE" ]; then echo "$CLAVE" >> /home/ubuntu/.ssh/authorized_keys; fi

# --- Swap de 2 GB (compilacion de Angular y Composer) ---
if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

# --- Docker Engine + Compose desde el repositorio oficial ---
# Reintenta hasta 10 min: al arrancar puede no haber salida a Internet todavia
export DEBIAN_FRONTEND=noninteractive
for i in $(seq 1 60); do apt-get update && break || sleep 10; done
apt-get install -y ca-certificates curl git
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) stable" > /etc/apt/sources.list.d/docker.list
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
usermod -aG docker ubuntu
systemctl enable --now docker

# --- Repositorio del proyecto ---
if [ ! -d /opt/smapa ]; then
  git clone --branch __RAMA__ https://github.com/AlonzoCP/-ASC-proyecto_smapa.git /opt/smapa
  chown -R ubuntu:ubuntu /opt/smapa
fi
touch /var/lib/smapa-userdata-ok
EOF

cat > "$TMP/edge.sh" <<'EOF'
#!/bin/bash
set -euxo pipefail
exec > /var/log/smapa-userdata.log 2>&1
hostnamectl set-hostname ec2-edge

# --- NAT para la subred privada (172.31.101.0/24) ---
cat > /usr/local/sbin/smapa-nat.sh <<'NAT'
#!/bin/bash
# Reaplica el NAT. Corre al arrancar y despues de Docker, porque
# Docker deja la cadena FORWARD en DROP.
sysctl -w net.ipv4.ip_forward=1
IF=$(ip route show default | awk '{print $5; exit}')
iptables -t nat -C POSTROUTING -s 172.31.101.0/24 -o "$IF" -j MASQUERADE 2>/dev/null \
  || iptables -t nat -A POSTROUTING -s 172.31.101.0/24 -o "$IF" -j MASQUERADE
iptables -N DOCKER-USER 2>/dev/null || true
iptables -C DOCKER-USER -s 172.31.101.0/24 -o "$IF" -j ACCEPT 2>/dev/null \
  || iptables -I DOCKER-USER -s 172.31.101.0/24 -o "$IF" -j ACCEPT
iptables -C DOCKER-USER -d 172.31.101.0/24 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT 2>/dev/null \
  || iptables -I DOCKER-USER -d 172.31.101.0/24 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
iptables -C FORWARD -j DOCKER-USER 2>/dev/null || iptables -I FORWARD -j DOCKER-USER
NAT
chmod 755 /usr/local/sbin/smapa-nat.sh
echo 'net.ipv4.ip_forward=1' > /etc/sysctl.d/90-smapa-nat.conf
cat > /etc/systemd/system/smapa-nat.service <<'UNIT'
[Unit]
Description=SMAPA - NAT de la subred privada
After=network-online.target docker.service
Wants=network-online.target
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/smapa-nat.sh
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now smapa-nat.service

__COMUN__

# Docker cambia FORWARD a DROP al iniciar: reaplicar el NAT
systemctl restart smapa-nat.service
EOF

cat > "$TMP/core.sh" <<'EOF'
#!/bin/bash
set -euxo pipefail
exec > /var/log/smapa-userdata.log 2>&1
hostnamectl set-hostname ec2-core

# Esperar a que el NAT de EC2-Edge de salida a Internet (hasta 10 min)
for i in $(seq 1 60); do curl -s -m 5 -o /dev/null https://download.docker.com && break || sleep 10; done

__COMUN__
EOF

# Reemplazar los marcadores (la llave publica no contiene "|")
for f in edge core; do
  awk -v comun="$TMP/comun.sh" '/^__COMUN__$/ { while ((getline l < comun) > 0) print l; next } { print }' \
    "$TMP/$f.sh" | sed -e "s|__CLAVE__|$CLAVE_COMPANERO|" -e "s|__RAMA__|$RAMA|" > "$TMP/$f-final.sh"
  bash -n "$TMP/$f-final.sh"
done

DISCO_EDGE='[{"DeviceName":"/dev/sda1","Ebs":{"VolumeSize":30,"VolumeType":"gp3","DeleteOnTermination":true}}]'
DISCO_CORE='[{"DeviceName":"/dev/sda1","Ebs":{"VolumeSize":40,"VolumeType":"gp3","DeleteOnTermination":true}}]'

# -------------------------------------------------------------
paso "EC2-Edge ($TIPO_EDGE, subred publica, 172.31.100.10)"
EDGE_ID=$(aws ec2 run-instances --image-id "$AMI" --instance-type "$TIPO_EDGE" --key-name "$LLAVE" \
  --subnet-id "$SUB_PUB" --private-ip-address 172.31.100.10 --security-group-ids "$SG_EDGE" \
  --block-device-mappings "$DISCO_EDGE" \
  --user-data "file://$TMP/edge-final.sh" \
  --tag-specifications "$(etiquetas instance $P-edge)" "$(etiquetas volume $P-edge-disco)" \
  --query 'Instances[0].InstanceId' --output text)
guardar EDGE_ID "$EDGE_ID"
aws ec2 wait instance-running --instance-ids "$EDGE_ID"
# Para hacer de NAT debe reenviar trafico que no es suyo
aws ec2 modify-instance-attribute --instance-id "$EDGE_ID" --no-source-dest-check

paso "Elastic IP para EC2-Edge"
ALLOC_ID=$(aws ec2 allocate-address --domain vpc \
  --tag-specifications "$(etiquetas elastic-ip $P-eip-edge)" --query AllocationId --output text)
guardar ALLOC_ID "$ALLOC_ID"
aws ec2 associate-address --instance-id "$EDGE_ID" --allocation-id "$ALLOC_ID" > /dev/null
IP_EDGE=$(aws ec2 describe-addresses --allocation-ids "$ALLOC_ID" --query 'Addresses[0].PublicIp' --output text)
guardar IP_EDGE "$IP_EDGE"

paso "Salida a Internet de la subred privada a traves de EC2-Edge"
aws ec2 create-route --route-table-id "$RT_PRIV" --destination-cidr-block 0.0.0.0/0 --instance-id "$EDGE_ID" > /dev/null

# -------------------------------------------------------------
paso "EC2-Core ($TIPO_CORE, subred privada, 172.31.101.10)"
CORE_ID=$(aws ec2 run-instances --image-id "$AMI" --instance-type "$TIPO_CORE" --key-name "$LLAVE" \
  --subnet-id "$SUB_PRIV" --private-ip-address 172.31.101.10 --security-group-ids "$SG_CORE" \
  --block-device-mappings "$DISCO_CORE" \
  --user-data "file://$TMP/core-final.sh" \
  --tag-specifications "$(etiquetas instance $P-core)" "$(etiquetas volume $P-core-disco)" \
  --query 'Instances[0].InstanceId' --output text)
guardar CORE_ID "$CORE_ID"
aws ec2 wait instance-running --instance-ids "$CORE_ID"

# -------------------------------------------------------------
paso "Listo"
cat <<EOF
Identificadores guardados en: $ESTADO

EC2-Edge  $EDGE_ID  IP publica $IP_EDGE  (privada 172.31.100.10)
EC2-Core  $CORE_ID  sin IP publica       (privada 172.31.101.10)

Docker y el repositorio se instalan solos en los proximos 5 a 10 minutos.
Agrega esto a ~/.ssh/config en tu equipo:

Host smapa-edge
  HostName $IP_EDGE
  User ubuntu
  IdentityFile ~/.ssh/smapa_equipo2
  IdentitiesOnly yes
Host smapa-core
  HostName 172.31.101.10
  User ubuntu
  IdentityFile ~/.ssh/smapa_equipo2
  IdentitiesOnly yes
  ProxyJump smapa-edge
EOF

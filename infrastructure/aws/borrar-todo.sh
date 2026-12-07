#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2
# Borra TODO lo creado por crear-linea-base.sh, en el orden que exige
# AWS, para no dejar recursos que sigan cobrando (instancias, discos,
# Elastic IP). Lee los identificadores de ~/equipo-2-smapa.env.
# El par de llaves no se borra.
#
# Uso: ./borrar-todo.sh   (pide escribir BORRAR para confirmar)
# =============================================================
set -uo pipefail

export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1
ESTADO="${ESTADO:-$HOME/equipo-2-smapa.env}"
[ -s "$ESTADO" ] || { echo "No existe $ESTADO: no hay nada que borrar."; exit 1; }
# shellcheck disable=SC1090
source "$ESTADO"

echo "Se borrara la infraestructura del equipo 2 (subredes, tablas de rutas, Security Groups, instancias, Elastic IP y discos; la VPC por defecto no se toca)."
read -r -p "Escribe BORRAR para continuar: " R
[ "$R" = "BORRAR" ] || { echo "Cancelado."; exit 1; }

paso() { printf '\n==> %s\n' "$*"; }
intentar() { "$@" > /dev/null 2>&1 && echo "    ok: $*" || echo "    (omitido) $*"; }

paso "Instancias"
IDS="${EDGE_ID:-} ${CORE_ID:-}"
if [ -n "${IDS// /}" ]; then
  # shellcheck disable=SC2086
  intentar aws ec2 terminate-instances --instance-ids $IDS
  # shellcheck disable=SC2086
  aws ec2 wait instance-terminated --instance-ids $IDS
fi

paso "Elastic IP"
if [ -n "${ALLOC_ID:-}" ]; then
  ASOC=$(aws ec2 describe-addresses --allocation-ids "$ALLOC_ID" --query 'Addresses[0].AssociationId' --output text 2>/dev/null)
  [ -n "$ASOC" ] && [ "$ASOC" != "None" ] && intentar aws ec2 disassociate-address --association-id "$ASOC"
  intentar aws ec2 release-address --allocation-id "$ALLOC_ID"
fi

paso "Security Groups"
# Despues del endurecimiento, cada grupo hace referencia al otro: AWS no deja
# borrar un grupo referenciado, asi que primero se vacian las reglas de ambos.
for sg in ${SG_CORE:-} ${SG_EDGE:-}; do
  for sentido in ingress egress; do
    campo=IpPermissions; [ "$sentido" = egress ] && campo=IpPermissionsEgress
    REGLAS=$(aws ec2 describe-security-groups --group-ids "$sg" --query "SecurityGroups[0].$campo" --output json 2>/dev/null)
    [ -n "$REGLAS" ] && [ "$REGLAS" != "[]" ] && [ "$REGLAS" != "null" ] \
      && intentar aws ec2 "revoke-security-group-$sentido" --group-id "$sg" --ip-permissions "$REGLAS"
  done
done
for sg in ${SG_CORE:-} ${SG_EDGE:-}; do intentar aws ec2 delete-security-group --group-id "$sg"; done

paso "Subredes y tablas de rutas"
for s in ${SUB_PUB:-} ${SUB_PRIV:-}; do intentar aws ec2 delete-subnet --subnet-id "$s"; done
for rt in ${RT_PUB:-} ${RT_PRIV:-}; do intentar aws ec2 delete-route-table --route-table-id "$rt"; done

# La VPC y el Internet Gateway son los POR DEFECTO de la cuenta (los usan
# todos los equipos): no se borran nunca.

paso "Discos y snapshots que dejo el cifrado (si los hay)"
for v in ${VIEJO_DISCO_EDGE:-} ${VIEJO_DISCO_CORE:-}; do intentar aws ec2 delete-volume --volume-id "$v"; done
for s in ${VIEJO_SNAP_EDGE:-} ${VIEJO_SNAP_CORE:-}; do intentar aws ec2 delete-snapshot --snapshot-id "$s"; done

paso "Comprobacion: recursos del equipo 2 que siguen existiendo"
aws ec2 describe-instances --filters Name=tag:Equipo,Values=equipo2 \
  'Name=instance-state-name,Values=pending,running,stopping,stopped' \
  --query 'Reservations[].Instances[].[InstanceId,State.Name]' --output text
aws ec2 describe-addresses --filters Name=tag:Equipo,Values=equipo2 --query 'Addresses[].PublicIp' --output text
aws ec2 describe-volumes --filters Name=tag:Equipo,Values=equipo2 --query 'Volumes[].VolumeId' --output text
aws ec2 describe-subnets --filters Name=tag:Equipo,Values=equipo2 --query 'Subnets[].SubnetId' --output text

mv "$ESTADO" "$ESTADO.borrado-$(date +%Y%m%d-%H%M%S)"
echo "Listo. Si las cuatro lineas anteriores estan vacias, no queda nada cobrando."

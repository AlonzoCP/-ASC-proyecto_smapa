#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 (Parte C) - Secretos en AWS Systems Manager Parameter Store
#
# Cada secreto es un parámetro SecureString cifrado con la llave KMS del
# equipo (alias/equipo-2-smapa), con el nombre /smapa/<instancia>/<VARIABLE>.
# El rol de las instancias solo puede LEERLOS (ssm:GetParameter* sobre
# /smapa/* y kms:Decrypt sobre esa llave); deploy.sh los trae a .env antes
# de levantar los contenedores. Ningún subcomando muestra los valores.
#
#   En la instancia (Edge o Core):
#     ./scripts/ops/secretos.sh subir core|edge      Migración inicial: copia los
#         secretos de .env a Parameter Store. Necesita el permiso temporal
#         de escritura (en CloudShell: preparar-servicios.sh secretos-abrir,
#         y al terminar secretos-cerrar).
#     ./scripts/ops/secretos.sh comprobar core|edge  ¿.env coincide con Parameter Store?
#
#   En CloudShell (usuario equipo2):
#     ./scripts/ops/secretos.sh listar               Nombres, llave, versión y fecha
#     ./scripts/ops/secretos.sh rotar core MYSQL_EXPORTER_PASSWORD
#         Genera un valor nuevo en Parameter Store. Se aplica con
#         ./scripts/ops/deploy.sh core --sin-construir (deploy.sh lo escribe
#         en .env, usuarios.sh hace ALTER USER y se recrean los contenedores).
#
# Rotación automática (rotar + deploy): MYSQL_EXPORTER_PASSWORD y
# MYSQL_BACKUP_PASSWORD. Los demás secretos tienen pasos manuales
# (docs/seguridad-u3.md, sección 3.3): cambiarlos solo en Parameter Store
# dejaría la base o Grafana con la contraseña antigua.
# =============================================================
set -euo pipefail
cd "$(dirname "$0")/../.."
# shellcheck source=scripts/ops/comun.sh
source scripts/ops/comun.sh

export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
LLAVE=alias/equipo-2-smapa
ROTABLES="MYSQL_EXPORTER_PASSWORD MYSQL_BACKUP_PASSWORD"
TMP=$(mktemp -d); chmod 700 "$TMP"; trap 'rm -rf "$TMP"' EXIT

uso() { sed -n '2,29p' "$0"; exit 1; }
nodo_valido() { [[ "${1:-}" == core || "${1:-}" == edge ]] || uso; }
existe() { aws ssm get-parameter --name "$1" --query Parameter.Version --output text > /dev/null 2>&1; }

# Guarda un valor sin ponerlo en la línea de comandos (no aparece en ps)
guardar() {   # guardar <nombre> <valor>
  local nombre="$1" valor="$2"
  if existe "$nombre"; then
    VALOR="$valor" NOMBRE="$nombre" python3 -c 'import json,os; print(json.dumps({"Name":os.environ["NOMBRE"],"Value":os.environ["VALOR"],"Type":"SecureString","KeyId":"'"$LLAVE"'","Overwrite":True}))' > "$TMP/p.json"
  else
    VALOR="$valor" NOMBRE="$nombre" python3 -c 'import json,os; print(json.dumps({"Name":os.environ["NOMBRE"],"Value":os.environ["VALOR"],"Type":"SecureString","KeyId":"'"$LLAVE"'","Tags":[{"Key":"Proyecto","Value":"SMAPA"},{"Key":"Equipo","Value":"equipo2"}]}))' > "$TMP/p.json"
  fi
  aws ssm put-parameter --cli-input-json "file://$TMP/p.json" --query Version --output text
  rm -f "$TMP/p.json"
}

case "${1:-}" in
  subir)
    nodo_valido "${2:-}"; NODO=$2
    [ -f .env ] || fallar "no existe .env en $(pwd)."
    if ! command -v aws > /dev/null; then
      sudo snap install aws-cli --classic > /dev/null && ok "AWS CLI instalada"
    fi
    paso "1/1" "Subiendo los secretos de $NODO a Parameter Store ($SSM_PREFIJO/$NODO/)"
    for k in $(secretos_de "$NODO"); do
      v=$(leer_env "$k")
      if pendiente "$v"; then aviso "$k no tiene valor en .env: se omite"; continue; fi
      ver=$(guardar "$SSM_PREFIJO/$NODO/$k" "$v") || fallar "no se pudo guardar $k." "¿Se ejecutó en CloudShell: ./infrastructure/aws/preparar-servicios.sh secretos-abrir ?"
      ok "$SSM_PREFIJO/$NODO/$k (SecureString, $LLAVE, versión $ver)"
    done
    echo
    echo "    Listo. Ahora, en CloudShell, quite el permiso de escritura:"
    echo "      ./infrastructure/aws/preparar-servicios.sh secretos-cerrar"
    ;;

  comprobar)
    nodo_valido "${2:-}"; NODO=$2
    paso "1/1" "Comparando .env con Parameter Store ($SSM_PREFIJO/$NODO/), sin mostrar valores"
    salida=$(aws ssm get-parameters-by-path --path "$SSM_PREFIJO/$NODO/" --with-decryption \
             --query 'Parameters[].[Name,Value,Version]' --output text) || fallar "no se pudo leer Parameter Store."
    [ -n "$salida" ] || fallar "Parameter Store no tiene secretos en $SSM_PREFIJO/$NODO/."
    while IFS=$'\t' read -r nombre valor version; do
      k=${nombre##*/}
      if [ "$(leer_env "$k")" = "$valor" ]; then ok "$k: igual en .env y en Parameter Store (versión $version)"
      else aviso "$k: DISTINTO (versión $version en Parameter Store). Aplíquelo con ./scripts/ops/deploy.sh $NODO --sin-construir"; fi
    done <<< "$salida"
    ;;

  listar)
    aws ssm describe-parameters --parameter-filters "Key=Path,Option=Recursive,Values=$SSM_PREFIJO" \
      --query 'Parameters[].{Nombre:Name,Tipo:Type,Llave:KeyId,Version:Version,Modificado:LastModifiedDate}' --output table
    ;;

  rotar)
    nodo_valido "${2:-}"; NODO=$2; K="${3:-}"
    [ -n "$K" ] || uso
    case " $ROTABLES " in
      *" $K "*) ;;
      *) fallar "$K no se rota con este comando." "Siga el procedimiento manual de docs/seguridad-u3.md (sección 3.3). Rotación automática: $ROTABLES" ;;
    esac
    existe "$SSM_PREFIJO/$NODO/$K" || fallar "$SSM_PREFIJO/$NODO/$K no existe." "Primero: ./scripts/ops/secretos.sh subir $NODO (en la instancia)"
    paso "1/1" "Rotando $SSM_PREFIJO/$NODO/$K"
    ver=$(guardar "$SSM_PREFIJO/$NODO/$K" "$(nueva_clave)")
    ok "Valor nuevo guardado (versión $ver). No se muestra."
    echo
    echo "    Para aplicarlo, en EC2-$NODO:"
    echo "      cd /opt/smapa && ./scripts/ops/deploy.sh $NODO --sin-construir"
    ;;

  *) uso ;;
esac

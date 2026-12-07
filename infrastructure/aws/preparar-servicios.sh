#!/usr/bin/env bash
# =============================================================
# SMAPA - Unidad 3 - Equipo 2
# Crea los servicios de AWS que NO dependen de la VPC:
#
#   rol         Rol de instancia equipo-2-smapa-ec2 (con el limite
#               BoundaryEstudiantes) y su instance profile
#   kms         Llave KMS equipo-2-smapa (alias/equipo-2-smapa),
#               con rotacion anual
#   bucket      Bucket de respaldos: SSE-KMS, versionado, sin acceso
#               publico, solo TLS y solo para equipo2 y su rol
#   permisos    Politica minima del rol (bucket, llave, /smapa/*,
#               Session Manager)
#   presupuesto Alerta de AWS Budgets por correo
#   secretos-abrir   Permiso TEMPORAL para que las instancias escriban en
#               Parameter Store (/smapa/*): solo para la migración inicial
#               (scripts/ops/secretos.sh subir core|edge)
#   secretos-cerrar  Quita ese permiso: el rol vuelve a ser de solo lectura
#   estado      Muestra lo creado (sirve de evidencia)
#   borrar      Elimina todo lo anterior (pide escribir BORRAR)
#
# Uso (en CloudShell, us-east-1):
#   ./preparar-servicios.sh rol
#   ./preparar-servicios.sh kms
#   ./preparar-servicios.sh bucket
#   ./preparar-servicios.sh permisos
#   CORREO=tu@correo.cl ./preparar-servicios.sh presupuesto
#
# Cada paso guarda su evidencia (fecha + comando + salida) en
# ~/evidencia/servicios/ y los identificadores en
# ~/equipo-2-smapa-servicios.env (distinto de ~/equipo-2-smapa.env,
# que es de crear-linea-base.sh).
#
# Por que la llave y el bucket NO delegan en "toda la cuenta":
# la cuenta la comparten unos 8 equipos con los mismos permisos
# (AmazonS3FullAccess, KMS PowerUser). Si la politica de la llave
# delegara en la cuenta (arn:...:root), cualquier equipo podria
# deshabilitarla; si el bucket no tuviera politica, cualquier equipo
# podria leer los respaldos. Por eso ambos solo aceptan al usuario
# equipo2 y al rol de la instancia.
# =============================================================
set -euo pipefail

export AWS_REGION=us-east-1 AWS_DEFAULT_REGION=us-east-1 AWS_PAGER=""
P=equipo-2-smapa
CUENTA=$(aws sts get-caller-identity --query Account --output text)
USUARIO_ARN=$(aws sts get-caller-identity --query Arn --output text)
ROL="$P-ec2"
ROL_ARN="arn:aws:iam::$CUENTA:role/$ROL"
BOUNDARY_ARN="arn:aws:iam::$CUENTA:policy/BoundaryEstudiantes"
ALIAS="alias/$P"
BUCKET="${BUCKET:-$P-respaldos-$CUENTA}"
ESTADO="${ESTADO:-$HOME/equipo-2-smapa-servicios.env}"
EVIDENCIA="${EVIDENCIA:-$HOME/evidencia/servicios}"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$EVIDENCIA"
touch "$ESTADO"

paso() { printf '\n==> %s\n' "$*"; }
guardar() { sed -i "/^$1=/d" "$ESTADO"; echo "$1=$2" >> "$ESTADO"; printf '    %s=%s\n' "$1" "$2"; }

# ev <archivo> <comando...>: ejecuta el comando y guarda fecha, comando y salida
ev() {
  local archivo="$EVIDENCIA/$1.txt"; shift
  {
    echo "# Fecha:   $(date -Is)"
    echo "# Usuario: $USUARIO_ARN"
    printf '# Comando:'; printf ' %q' "$@"; echo; echo
    "$@" 2>&1
  } > "$archivo" || true
  cat "$archivo"
}

existe_rol()   { aws iam get-role --role-name "$ROL" > /dev/null 2>&1; }
id_llave()     { aws kms describe-key --key-id "$ALIAS" --query KeyMetadata.KeyId --output text 2>/dev/null || true; }
existe_bucket(){ aws s3api head-bucket --bucket "$BUCKET" > /dev/null 2>&1; }

# -------------------------------------------------------------
paso_rol() {
  paso "Rol de instancia $ROL"
  if existe_rol; then
    echo "    El rol ya existe."
  else
    cat > "$TMP/confianza.json" <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "SoloInstanciasEC2",
    "Effect": "Allow",
    "Principal": { "Service": "ec2.amazonaws.com" },
    "Action": "sts:AssumeRole"
  }]
}
EOF
    aws iam create-role --role-name "$ROL" \
      --description "SMAPA equipo 2: rol de las instancias EC2 (permisos minimos)" \
      --assume-role-policy-document "file://$TMP/confianza.json" \
      --permissions-boundary "$BOUNDARY_ARN" \
      --tags Key=Proyecto,Value=SMAPA Key=Equipo,Value=equipo2 > /dev/null
    echo "    Rol creado."
  fi
  if ! aws iam get-instance-profile --instance-profile-name "$ROL" > /dev/null 2>&1; then
    # Sin etiquetas: la cuenta no permite iam:TagInstanceProfile. El perfil se
    # identifica por su nombre (equipo-2-smapa-ec2), igual que el rol.
    aws iam create-instance-profile --instance-profile-name "$ROL" > /dev/null
    aws iam add-role-to-instance-profile --instance-profile-name "$ROL" --role-name "$ROL"
    echo "    Instance profile creado."
  fi
  guardar ROL_ARN "$ROL_ARN"
  guardar INSTANCE_PROFILE "$ROL"
  ev 01-rol aws iam get-role --role-name "$ROL" \
    --query 'Role.{Rol:RoleName,Arn:Arn,Boundary:PermissionsBoundary.PermissionsBoundaryArn,Confianza:AssumeRolePolicyDocument,Etiquetas:Tags}'
}

# -------------------------------------------------------------
paso_kms() {
  paso "Llave KMS $ALIAS"
  existe_rol || { echo "Primero: ./preparar-servicios.sh rol (la politica de la llave nombra al rol)"; exit 1; }
  local KEY_ID; KEY_ID=$(id_llave)
  if [ -n "$KEY_ID" ] && [ "$KEY_ID" != "None" ]; then
    echo "    La llave ya existe: $KEY_ID"
  else
    cat > "$TMP/llave.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AdministracionYUsoEquipo2",
      "Effect": "Allow",
      "Principal": { "AWS": "$USUARIO_ARN" },
      "Action": "kms:*",
      "Resource": "*"
    },
    {
      "Sid": "UsoRolInstancia",
      "Effect": "Allow",
      "Principal": { "AWS": "$ROL_ARN" },
      "Action": ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"],
      "Resource": "*"
    }
  ]
}
EOF
    KEY_ID=$(aws kms create-key --description "SMAPA equipo 2: respaldos, parametros y discos" \
      --policy "file://$TMP/llave.json" \
      --tags TagKey=Proyecto,TagValue=SMAPA TagKey=Equipo,TagValue=equipo2 \
      --query KeyMetadata.KeyId --output text)
    aws kms create-alias --alias-name "$ALIAS" --target-key-id "$KEY_ID"
    echo "    Llave creada: $KEY_ID"
  fi
  aws kms enable-key-rotation --key-id "$KEY_ID"
  local KEY_ARN; KEY_ARN=$(aws kms describe-key --key-id "$KEY_ID" --query KeyMetadata.Arn --output text)
  guardar KMS_KEY_ID "$KEY_ID"
  guardar KMS_KEY_ARN "$KEY_ARN"
  ev 02-kms-llave aws kms describe-key --key-id "$KEY_ID" \
    --query 'KeyMetadata.{Id:KeyId,Arn:Arn,Estado:KeyState,Uso:KeyUsage,Tipo:KeySpec,Origen:Origin}'
  ev 03-kms-rotacion aws kms get-key-rotation-status --key-id "$KEY_ID"
  ev 04-kms-politica aws kms get-key-policy --key-id "$KEY_ID" --policy-name default --output text
}

# -------------------------------------------------------------
paso_bucket() {
  paso "Bucket de respaldos $BUCKET"
  local KEY_ARN; KEY_ARN=$(aws kms describe-key --key-id "$ALIAS" --query KeyMetadata.Arn --output text 2>/dev/null) \
    || { echo "Primero: ./preparar-servicios.sh kms"; exit 1; }
  if existe_bucket; then
    echo "    El bucket ya existe."
  else
    aws s3api create-bucket --bucket "$BUCKET" > /dev/null   # us-east-1: sin LocationConstraint
    echo "    Bucket creado."
  fi
  aws s3api put-bucket-tagging --bucket "$BUCKET" \
    --tagging 'TagSet=[{Key=Proyecto,Value=SMAPA},{Key=Equipo,Value=equipo2}]'
  aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
  aws s3api put-bucket-ownership-controls --bucket "$BUCKET" \
    --ownership-controls 'Rules=[{ObjectOwnership=BucketOwnerEnforced}]'
  aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
  aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration \
    "{\"Rules\":[{\"ApplyServerSideEncryptionByDefault\":{\"SSEAlgorithm\":\"aws:kms\",\"KMSMasterKeyID\":\"$KEY_ARN\"},\"BucketKeyEnabled\":true}]}"
  # Versiones antiguas: se borran a los 30 dias (controla el costo)
  aws s3api put-bucket-lifecycle-configuration --bucket "$BUCKET" --lifecycle-configuration '{
    "Rules": [{
      "ID": "versiones-antiguas-30-dias",
      "Status": "Enabled",
      "Filter": { "Prefix": "" },
      "NoncurrentVersionExpiration": { "NoncurrentDays": 30 },
      "AbortIncompleteMultipartUpload": { "DaysAfterInitiation": 7 }
    }]
  }' > /dev/null
  cat > "$TMP/bucket.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "SoloConexionesTLS",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": ["arn:aws:s3:::$BUCKET", "arn:aws:s3:::$BUCKET/*"],
      "Condition": { "Bool": { "aws:SecureTransport": "false" } }
    },
    {
      "Sid": "SoloEquipo2YSuRol",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": ["arn:aws:s3:::$BUCKET", "arn:aws:s3:::$BUCKET/*"],
      "Condition": { "StringNotEquals": { "aws:PrincipalArn": ["$USUARIO_ARN", "$ROL_ARN"] } }
    },
    {
      "Sid": "SoloCifradoConKMS",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::$BUCKET/*",
      "Condition": { "StringNotEquals": { "s3:x-amz-server-side-encryption": "aws:kms" }, "Null": { "s3:x-amz-server-side-encryption": "false" } }
    }
  ]
}
EOF
  aws s3api put-bucket-policy --bucket "$BUCKET" --policy "file://$TMP/bucket.json"
  guardar BUCKET "$BUCKET"
  ev 05-bucket-cifrado      aws s3api get-bucket-encryption --bucket "$BUCKET"
  ev 06-bucket-versionado   aws s3api get-bucket-versioning --bucket "$BUCKET"
  ev 07-bucket-acceso-publico aws s3api get-public-access-block --bucket "$BUCKET"
  ev 08-bucket-politica     aws s3api get-bucket-policy --bucket "$BUCKET" --query Policy --output text
  ev 09-bucket-ciclo-de-vida aws s3api get-bucket-lifecycle-configuration --bucket "$BUCKET"
  # Prueba: una subida de prueba queda cifrada con la llave del equipo
  echo "prueba $(date -Is)" > "$TMP/prueba.txt"
  aws s3 cp "$TMP/prueba.txt" "s3://$BUCKET/pruebas/prueba.txt" > /dev/null
  ev 10-bucket-objeto-cifrado aws s3api head-object --bucket "$BUCKET" --key pruebas/prueba.txt \
    --query '{Cifrado:ServerSideEncryption,Llave:SSEKMSKeyId,BucketKey:BucketKeyEnabled,Version:VersionId}'
}

# -------------------------------------------------------------
paso_permisos() {
  paso "Politica minima del rol $ROL"
  existe_rol || { echo "Primero: ./preparar-servicios.sh rol"; exit 1; }
  local KEY_ARN; KEY_ARN=$(aws kms describe-key --key-id "$ALIAS" --query KeyMetadata.Arn --output text 2>/dev/null) \
    || { echo "Primero: ./preparar-servicios.sh kms"; exit 1; }
  existe_bucket || { echo "Primero: ./preparar-servicios.sh bucket"; exit 1; }
  cat > "$TMP/permisos.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ListarSoloElBucketDeRespaldos",
      "Effect": "Allow",
      "Action": ["s3:ListBucket", "s3:ListBucketVersions"],
      "Resource": "arn:aws:s3:::$BUCKET"
    },
    {
      "Sid": "SubirYLeerRespaldosSinBorrar",
      "Effect": "Allow",
      "Action": ["s3:PutObject", "s3:GetObject", "s3:GetObjectVersion"],
      "Resource": "arn:aws:s3:::$BUCKET/*"
    },
    {
      "Sid": "UsarSoloLaLlaveDelEquipo",
      "Effect": "Allow",
      "Action": ["kms:Encrypt", "kms:Decrypt", "kms:GenerateDataKey", "kms:DescribeKey"],
      "Resource": "$KEY_ARN"
    },
    {
      "Sid": "LeerSoloLosParametrosDeSmapa",
      "Effect": "Allow",
      "Action": ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"],
      "Resource": "arn:aws:ssm:$AWS_REGION:$CUENTA:parameter/smapa/*"
    },
    {
      "Sid": "SessionManagerSinRecursoEspecifico",
      "Effect": "Allow",
      "Action": [
        "ssm:UpdateInstanceInformation",
        "ssmmessages:CreateControlChannel", "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel", "ssmmessages:OpenDataChannel",
        "ec2messages:AcknowledgeMessage", "ec2messages:DeleteMessage", "ec2messages:FailMessage",
        "ec2messages:GetEndpoint", "ec2messages:GetMessages", "ec2messages:SendReply"
      ],
      "Resource": "*"
    }
  ]
}
EOF
  aws iam put-role-policy --role-name "$ROL" --policy-name "$P-ec2-minimo" \
    --policy-document "file://$TMP/permisos.json"
  ev 11-rol-politica aws iam get-role-policy --role-name "$ROL" --policy-name "$P-ec2-minimo"
}

# -------------------------------------------------------------
# Permiso temporal de escritura en Parameter Store para el rol de las
# instancias. Los secretos ya están en .env de cada instancia; la forma de
# subirlos sin que pasen por la consola ni por el chat es que la propia
# instancia los escriba (scripts/ops/secretos.sh subir). Después se quita.
paso_secretos_abrir() {
  paso "Permiso TEMPORAL de escritura en Parameter Store para $ROL"
  existe_rol || { echo "Primero: ./preparar-servicios.sh rol"; exit 1; }
  cat > "$TMP/temporal.json" <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "MigracionDeSecretosTemporal",
      "Effect": "Allow",
      "Action": ["ssm:PutParameter", "ssm:AddTagsToResource"],
      "Resource": "arn:aws:ssm:$AWS_REGION:$CUENTA:parameter/smapa/*"
    }
  ]
}
EOF
  aws iam put-role-policy --role-name "$ROL" --policy-name "$P-ec2-escritura-temporal" \
    --policy-document "file://$TMP/temporal.json"
  ev 15-secretos-permiso-temporal aws iam list-role-policies --role-name "$ROL"
  echo "    IAM tarda unos segundos en aplicarlo. Al terminar: ./preparar-servicios.sh secretos-cerrar"
}

paso_secretos_cerrar() {
  paso "Quitar el permiso temporal de escritura en Parameter Store"
  aws iam delete-role-policy --role-name "$ROL" --policy-name "$P-ec2-escritura-temporal" 2>/dev/null \
    && echo "    Permiso quitado." || echo "    No estaba."
  ev 16-secretos-rol-solo-lectura aws iam list-role-policies --role-name "$ROL"
  ev 17-secretos-parametros aws ssm describe-parameters \
    --parameter-filters "Key=Path,Option=Recursive,Values=/smapa" \
    --query 'Parameters[].{Nombre:Name,Tipo:Type,Llave:KeyId,Version:Version,Modificado:LastModifiedDate}' --output table
}

# -------------------------------------------------------------
paso_presupuesto() {
  paso "Alerta de AWS Budgets"
  : "${CORREO:?Indica el correo: CORREO=tu@correo.cl ./preparar-servicios.sh presupuesto}"
  local MONTO="${PRESUPUESTO_USD:-30}"
  if aws budgets describe-budget --account-id "$CUENTA" --budget-name "$P" > /dev/null 2>&1; then
    echo "    El presupuesto ya existe."
  else
    # Filtra por la etiqueta Equipo=equipo2. Solo cuenta costos si la etiqueta
    # esta activada como "etiqueta de asignacion de costos" en la cuenta.
    cat > "$TMP/presupuesto.json" <<EOF
{
  "BudgetName": "$P",
  "BudgetLimit": { "Amount": "$MONTO", "Unit": "USD" },
  "TimeUnit": "MONTHLY",
  "BudgetType": "COST",
  "CostFilters": { "TagKeyValue": ["user:Equipo\$equipo2"] }
}
EOF
    cat > "$TMP/avisos.json" <<EOF
[
  { "Notification": { "NotificationType": "ACTUAL", "ComparisonOperator": "GREATER_THAN", "Threshold": 50, "ThresholdType": "PERCENTAGE" },
    "Subscribers": [{ "SubscriptionType": "EMAIL", "Address": "$CORREO" }] },
  { "Notification": { "NotificationType": "ACTUAL", "ComparisonOperator": "GREATER_THAN", "Threshold": 80, "ThresholdType": "PERCENTAGE" },
    "Subscribers": [{ "SubscriptionType": "EMAIL", "Address": "$CORREO" }] },
  { "Notification": { "NotificationType": "FORECASTED", "ComparisonOperator": "GREATER_THAN", "Threshold": 100, "ThresholdType": "PERCENTAGE" },
    "Subscribers": [{ "SubscriptionType": "EMAIL", "Address": "$CORREO" }] }
]
EOF
    aws budgets create-budget --account-id "$CUENTA" \
      --budget "file://$TMP/presupuesto.json" \
      --notifications-with-subscribers "file://$TMP/avisos.json"
    echo "    Presupuesto creado: US\$ $MONTO al mes, avisos al 50 %, al 80 % y si el pronostico supera el 100 %."
  fi
  ev 12-presupuesto aws budgets describe-budget --account-id "$CUENTA" --budget-name "$P"
  ev 13-presupuesto-avisos aws budgets describe-notifications-for-budget --account-id "$CUENTA" --budget-name "$P"
  ev 14-etiqueta-de-costos aws ce list-cost-allocation-tags --tag-keys Equipo
}

# -------------------------------------------------------------
paso_estado() {
  paso "Estado"
  cat "$ESTADO"
  echo; echo "Evidencia en $EVIDENCIA:"; ls -1 "$EVIDENCIA"
}

# -------------------------------------------------------------
paso_borrar() {
  paso "Borrar los servicios del equipo 2 (rol, llave, bucket y presupuesto)"
  read -r -p "Escribe BORRAR para continuar: " R
  [ "$R" = "BORRAR" ] || { echo "Cancelado."; exit 1; }
  if existe_bucket; then
    # Un bucket con versionado solo se borra vacio: hay que borrar cada version
    python3 - "$BUCKET" <<'PY'
import json, subprocess, sys
bucket = sys.argv[1]
out = subprocess.run(["aws", "s3api", "list-object-versions", "--bucket", bucket, "--output", "json"],
                     capture_output=True, text=True, check=True).stdout or "{}"
d = json.loads(out)
objetos = [{"Key": v["Key"], "VersionId": v["VersionId"]}
           for v in (d.get("Versions") or []) + (d.get("DeleteMarkers") or [])]
for i in range(0, len(objetos), 1000):
    subprocess.run(["aws", "s3api", "delete-objects", "--bucket", bucket,
                    "--delete", json.dumps({"Objects": objetos[i:i + 1000], "Quiet": True})], check=True)
print(f"    {len(objetos)} versiones borradas")
PY
    aws s3api delete-bucket --bucket "$BUCKET" && echo "    Bucket borrado."
  fi
  aws budgets delete-budget --account-id "$CUENTA" --budget-name "$P" 2>/dev/null && echo "    Presupuesto borrado." || true
  # Secretos de Parameter Store (/smapa/*)
  NOMBRES=$(aws ssm describe-parameters --parameter-filters "Key=Path,Option=Recursive,Values=/smapa" \
            --query 'Parameters[].Name' --output text 2>/dev/null || true)
  if [ -n "$NOMBRES" ] && [ "$NOMBRES" != None ]; then
    # shellcheck disable=SC2086
    aws ssm delete-parameters --names $NOMBRES > /dev/null && echo "    Parametros /smapa/* borrados."
  fi
  if existe_rol; then
    aws iam delete-role-policy --role-name "$ROL" --policy-name "$P-ec2-escritura-temporal" 2>/dev/null || true
    aws iam delete-role-policy --role-name "$ROL" --policy-name "$P-ec2-minimo" 2>/dev/null || true
    aws iam remove-role-from-instance-profile --instance-profile-name "$ROL" --role-name "$ROL" 2>/dev/null || true
    aws iam delete-instance-profile --instance-profile-name "$ROL" 2>/dev/null || true
    aws iam delete-role --role-name "$ROL" && echo "    Rol borrado."
  fi
  local KEY_ID; KEY_ID=$(id_llave)
  if [ -n "$KEY_ID" ] && [ "$KEY_ID" != "None" ]; then
    aws kms delete-alias --alias-name "$ALIAS"
    # KMS no borra al instante: la llave queda deshabilitada 7 dias y luego se elimina
    aws kms schedule-key-deletion --key-id "$KEY_ID" --pending-window-in-days 7 > /dev/null
    echo "    Llave programada para borrarse en 7 dias."
  fi
  : > "$ESTADO"
}

case "${1:-}" in
  rol) paso_rol ;;
  kms) paso_kms ;;
  bucket) paso_bucket ;;
  permisos) paso_permisos ;;
  presupuesto) paso_presupuesto ;;
  secretos-abrir) paso_secretos_abrir ;;
  secretos-cerrar) paso_secretos_cerrar ;;
  estado) paso_estado ;;
  borrar) paso_borrar ;;
  *) sed -n '2,36p' "$0"; exit 1 ;;
esac

#!/usr/bin/env bash
set -euo pipefail

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_DIR="/backups"
DUMP_FILE="${BACKUP_DIR}/smapa_full_${TIMESTAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"
echo "[SMAPA] Generando respaldo lógico de MySQL..."
docker exec smapa-mysql-primary mysqldump \
  -uroot -p"${MYSQL_ROOT_PASSWORD}" \
  --single-transaction --routines --triggers --databases smapa \
  | gzip > "$DUMP_FILE"

echo "[SMAPA] Respaldo generado en: $DUMP_FILE"
# En el Bloque 3 (Día 2) se habilitará la siguiente línea con el bucket S3:
# aws s3 cp "$DUMP_FILE" "s3://${S3_BACKUP_BUCKET}/mysql/" --sse AES256
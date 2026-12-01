#!/usr/bin/env bash
set -euo pipefail

NODE_TYPE="${1:-}"
if [[ "$NODE_TYPE" != "edge" && "$NODE_TYPE" != "core" ]]; then
  echo "Uso: ./deploy.sh [edge|core]"
  exit 1
fi

COMPOSE_FILE="compose.${NODE_TYPE}.yml"
echo "[SMAPA] Levantando stack $NODE_TYPE usando $COMPOSE_FILE..."
docker compose -f "$COMPOSE_FILE" --env-file .env up -d --build
docker compose -f "$COMPOSE_FILE" ps
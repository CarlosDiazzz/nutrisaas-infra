#!/usr/bin/env bash
# Apaga el stack de usabilidad y BORRA su base de datos (todo es ficticio). Uso: usabilidad/bajar.sh
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$AQUI/.." && pwd)"
docker compose -p nutrisaas-usab --env-file "$AQUI/.env.usabilidad" \
  -f "$RAIZ/docker-compose.yml" -f "$RAIZ/docker-compose.local.yml" -f "$AQUI/docker-compose.usabilidad.yml" \
  down -v --remove-orphans
rm -f "$AQUI/.env.usabilidad"

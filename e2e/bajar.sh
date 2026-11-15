#!/usr/bin/env bash
# Apaga el stack de pruebas E2E y BORRA sus volúmenes (la base de datos de pruebas). Uso: e2e/bajar.sh
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
docker compose -p nutrisaas-e2e --env-file "$AQUI/.env.e2e" \
  -f "$AQUI/../produccion/docker-compose.prod.yml" \
  -f "$AQUI/../produccion/docker-compose.ensayo.yml" \
  -f "$AQUI/docker-compose.e2e.yml" down -v --remove-orphans
rm -f "$AQUI/.env.e2e"

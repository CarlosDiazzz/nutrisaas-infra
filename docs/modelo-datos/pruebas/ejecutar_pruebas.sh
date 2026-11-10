#!/usr/bin/env bash
# Crea una base limpia, aplica V1–V4_1 y ejecuta las pruebas de integridad y concurrencia.
#
# Uso:
#   Modo local (psql instalado):
#     PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD=... ./pruebas/ejecutar_pruebas.sh
#   Modo Docker (contenedor "db" del docker-compose de nutrisaas-infra, ya levantado):
#     USAR_DOCKER=1 ./pruebas/ejecutar_pruebas.sh
#     (toma POSTGRES_USER del .env de nutrisaas-infra)
#   Base de pruebas: variable DB (por defecto nutrisaas_pruebas; se borra y se recrea).
set -euo pipefail
cd "$(dirname "$0")/.."
RAIZ_INFRA=$(cd ../.. && pwd)
DB=${DB:-nutrisaas_pruebas}

if [ "${USAR_DOCKER:-0}" = "1" ]; then
  [ -f "$RAIZ_INFRA/.env" ] || { echo "Falta $RAIZ_INFRA/.env (copia .env.example)"; exit 1; }
  # shellcheck disable=SC1091
  POSTGRES_USER=$(grep -E '^POSTGRES_USER=' "$RAIZ_INFRA/.env" | cut -d= -f2-)
  # Dentro del contenedor psql entra por socket local, sin contraseña.
  PSQL_BASE="docker compose --project-directory $RAIZ_INFRA exec -T db psql -U $POSTGRES_USER"
else
  PSQL_BASE="psql"
fi

psql_db() { $PSQL_BASE "$@"; }

psql_db -q -d postgres -c "DROP DATABASE IF EXISTS $DB;" -c "CREATE DATABASE $DB;"
for f in migraciones/V1__*.sql migraciones/V2__*.sql migraciones/V2_[0-9]*__*.sql migraciones/V3__*.sql migraciones/V3_[0-9]*__*.sql migraciones/V4__*.sql migraciones/V4_[0-9]*__*.sql; do
  # "-f -" lee de stdin: funciona igual en local y dentro del contenedor.
  psql_db -q -v ON_ERROR_STOP=1 -d "$DB" -f - < "$f"
  echo "Migración aplicada: $f"
done
psql_db -v ON_ERROR_STOP=1 -d "$DB" -f - < pruebas/pruebas_integridad.sql 2>&1 | sed -E 's/^psql:[^ ]+ NOTICE: +//'
PSQL="$PSQL_BASE -d $DB" ./pruebas/prueba_concurrencia.sh

#!/bin/sh
# Se ejecuta DENTRO del contenedor de respaldo (lo lanza restaurar.sh). La llave privada llega por la entrada
# estándar y solo vive en la memoria de este proceso (tmpfs), nunca en disco.
# Descifra /entrada/<archivo>, restaura con pg_restore en la base PG* y verifica contra el manifiesto.
set -eu
archivo="/entrada/$1"
llave=$(mktemp -p /dev/shm); trap 'rm -f "$llave"' EXIT
cat > "$llave"
[ -s "$llave" ] || { echo "No llegó la llave privada por la entrada estándar" >&2; exit 2; }

if [ -f "$archivo.sha256" ] || [ -f "/entrada/$1.sha256" ]; then
  ( cd /entrada && sha256sum -c "$1.sha256" ) || { echo "La suma de verificación NO coincide: archivo dañado" >&2; exit 3; }
fi

echo "Descifrando y restaurando…"
age -d -i "$llave" "$archivo" | pg_restore --no-owner --no-acl --exit-on-error --clean --if-exists -d "$PGDATABASE" \
  || { echo "Falló el descifrado o pg_restore" >&2; exit 4; }

echo "Verificando…"
ultima=$(psql -Atc "select version from flyway_schema_history where success order by installed_rank desc limit 1")
rango=$(psql -Atc "select coalesce(max(installed_rank),0) from flyway_schema_history where success")
tablas=$(psql -Atc "select count(*) from pg_tables where schemaname='public'")
fallidas=$(psql -Atc "select count(*) from flyway_schema_history where not success")
huerfanos=$(psql -Atc "select count(*) from pg_constraint where contype='f' and not convalidated")
echo "  Última migración de Flyway: $ultima (rango $rango); migraciones fallidas: $fallidas"
echo "  Tablas públicas: $tablas; llaves foráneas sin validar: $huerfanos"
[ "$fallidas" = 0 ] && [ "$huerfanos" = 0 ] && [ "$tablas" -gt 0 ] || { echo "Verificación de integridad FALLÓ" >&2; exit 5; }

manifiesto="/entrada/${1%.dump.age}.manifiesto.txt"
if [ -f "$manifiesto" ]; then
  malos=0
  [ "$(grep '^version_flyway=' "$manifiesto" | cut -d= -f2)" = "$rango" ] || { echo "  ✗ versión de Flyway distinta del manifiesto"; malos=1; }
  for t in $(grep '^tabla\.' "$manifiesto" | cut -d= -f1 | cut -d. -f2); do
    esperado=$(grep "^tabla\.$t=" "$manifiesto" | cut -d= -f2)
    real=$(psql -Atc "select count(*) from \"$t\"")
    [ "$esperado" = "$real" ] || { echo "  ✗ $t: esperado $esperado, restaurado $real"; malos=1; }
  done
  [ "$malos" = 0 ] || { echo "El contenido restaurado NO coincide con el manifiesto" >&2; exit 6; }
  echo "  Conteos de todas las tablas coinciden con el manifiesto del respaldo"
else
  echo "  (sin manifiesto: solo se verificó la integridad)"
fi
echo "Verificación correcta."

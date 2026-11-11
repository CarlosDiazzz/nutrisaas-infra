#!/bin/sh
# Respaldo completo: pg_dump -Fc -> cifrado con age (llave PÚBLICA) -> copia local y externa -> rotación -> ping.
# Termina con código distinto de cero si algo falla (y avisa al monitoreo con /fail).
# Variables: PGHOST PGUSER PGPASSWORD PGDATABASE, AGE_LLAVE_PUBLICA (age1...), RESPALDO_DESTINO (destino de rclone,
#            p. ej. b2:bucket/nutrisaas; vacío = solo copia local), PING_URL (opcional), RESPALDOS_DIR (/respaldos).
set -eu
# Un fallo de pg_dump dentro de una tubería (pg_dump | age) debe romper el respaldo, no solo el de age.
set -o pipefail
DIR="${RESPALDOS_DIR:-/respaldos}"
sello=$(date +%Y%m%d-%H%M%S)
base="nutrisaas-$sello"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

avisar() { # $1 = "" | /fail | /start
  [ -n "${PING_URL:-}" ] || return 0
  wget -q -T 10 -O /dev/null "${PING_URL}$1" 2>/dev/null || echo "aviso: no se pudo avisar al monitoreo" >&2
}
fallar() { echo "ERROR en el respaldo: $1" >&2; avisar /fail; exit 1; }

[ -n "${AGE_LLAVE_PUBLICA:-}" ] || fallar "falta AGE_LLAVE_PUBLICA"
case "$AGE_LLAVE_PUBLICA" in age1*) ;; *) fallar "AGE_LLAVE_PUBLICA no parece una llave pública de age (age1...)" ;; esac
mkdir -p "$DIR" || fallar "no se pudo crear $DIR"
avisar /start
inicio=$(date +%s)

# 1. Manifiesto PRIMERO (solo versión de Flyway y conteos por tabla, sin datos de pacientes). Si la base no responde,
#    el respaldo falla aquí, antes de producir un archivo vacío que parezca bueno.
rango=$(psql -Atc "select coalesce(max(installed_rank),0) from flyway_schema_history where success") \
  || fallar "no se pudo consultar la base de datos"
[ "${rango:-0}" -gt 0 ] 2>/dev/null || fallar "la base no tiene migraciones de Flyway: ¿es la base correcta?"
tablas=$(psql -Atc "select tablename from pg_tables where schemaname='public' order by 1") \
  || fallar "no se pudieron listar las tablas"
{
  echo "version_flyway=$rango"
  echo "ultima_migracion=$(psql -Atc "select version from flyway_schema_history where success order by installed_rank desc limit 1")"
  for t in $tablas; do
    echo "tabla.$t=$(psql -Atc "select count(*) from \"$t\"")" || exit 1
  done
} > "$tmp/$base.manifiesto.txt" || fallar "no se pudo generar el manifiesto"
[ "$(grep -c '^tabla\.' "$tmp/$base.manifiesto.txt")" -gt 0 ] || fallar "el manifiesto quedó sin tablas"

# 2. Volcado en formato custom, sin pasar nunca el texto plano por el disco: pg_dump | age (con pipefail).
pg_dump -Fc --no-owner --no-acl | age -r "$AGE_LLAVE_PUBLICA" -o "$tmp/$base.dump.age" \
  || fallar "pg_dump o el cifrado fallaron"
# Un volcado real de esta base pesa mucho más que unos cientos de bytes (el cifrado solo añade la cabecera).
[ "$(wc -c < "$tmp/$base.dump.age")" -gt 2048 ] || fallar "el respaldo es sospechosamente pequeño"

# 3. Suma de verificación del archivo cifrado.
( cd "$tmp" && sha256sum "$base.dump.age" > "$base.dump.age.sha256" )

# 4. Copia local.
cp "$tmp/$base".* "$DIR/" || fallar "no se pudo copiar a $DIR"

# 5. Copia externa (rclone) y comprobación.
if [ -n "${RESPALDO_DESTINO:-}" ]; then
  rclone copy "$tmp" "$RESPALDO_DESTINO" --include "$base.*" || fallar "rclone no pudo subir al destino externo"
  rclone check "$tmp" "$RESPALDO_DESTINO" --include "$base.*" --one-way >/dev/null 2>&1 \
    || fallar "el destino externo no coincide con el respaldo local"
fi

# 6. Rotación 7/4/6 en la copia local y en la externa.
sobran=$(ls "$DIR" | rotar.sh)
for n in $sobran; do rm -f "$DIR/$n" "$DIR/${n%.dump.age}.manifiesto.txt" "$DIR/$n.sha256"; done
if [ -n "${RESPALDO_DESTINO:-}" ]; then
  sobran_ext=$(rclone lsf "$RESPALDO_DESTINO" --files-only | rotar.sh) || fallar "no se pudo listar el destino externo"
  for n in $sobran_ext; do
    rclone deletefile "$RESPALDO_DESTINO/$n" || fallar "no se pudo borrar $n del destino externo"
    rclone deletefile "$RESPALDO_DESTINO/${n%.dump.age}.manifiesto.txt" 2>/dev/null || true
    rclone deletefile "$RESPALDO_DESTINO/$n.sha256" 2>/dev/null || true
  done
fi

echo "Respaldo $base.dump.age listo ($(wc -c < "$DIR/$base.dump.age") bytes, $(( $(date +%s) - inicio )) s)"
avisar ""

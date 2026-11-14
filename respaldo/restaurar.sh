#!/bin/bash
# Restaura un respaldo cifrado y lo verifica.
#   restaurar.sh <respaldo.dump.age> [--llave <archivo>] [--conservar] [--sobre-produccion]
# · Por defecto restaura en un contenedor PostgreSQL TEMPORAL (sin puertos) y lo borra al terminar: sirve para
#   comprobar que el respaldo es válido sin tocar nada.
# · --conservar deja vivo el contenedor temporal (nutrisaas-restauracion) para inspeccionarlo.
# · --sobre-produccion restaura sobre la base del servidor (red nutrisaas_datos; credenciales de .env.prod).
#   Reemplaza los datos actuales: pide confirmación escrita.
# La llave PRIVADA de age se pasa solo en este momento: con --llave <archivo> o por la entrada estándar
# (por ejemplo:  pbpaste | ./restaurar.sh archivo.dump.age ). Nunca se guarda en el servidor.
set -euo pipefail
aqui=$(cd "$(dirname "$0")" && pwd)
IMAGEN="${IMAGEN_RESPALDO:-nutrisaas-respaldo:local}"
PG_IMAGEN="${PG_IMAGEN:-postgres:18}"

archivo=""; llave=""; conservar=0; prod=0
while [ $# -gt 0 ]; do
  case "$1" in
    --llave) llave="$2"; shift 2 ;;
    --conservar) conservar=1; shift ;;
    --sobre-produccion) prod=1; shift ;;
    -*) echo "Opción desconocida: $1" >&2; exit 1 ;;
    *) archivo="$1"; shift ;;
  esac
done
[ -f "$archivo" ] || { echo "Uso: $0 <respaldo.dump.age> [--llave <archivo>] [--conservar] [--sobre-produccion]" >&2; exit 1; }
if [ -n "$llave" ]; then [ -f "$llave" ] || { echo "No existe la llave $llave" >&2; exit 1; }; exec 3<"$llave"; else exec 3<&0; fi
archivo=$(readlink -f "$archivo"); dir=$(dirname "$archivo"); nombre=$(basename "$archivo")
inicio=$(date +%s)

if [ "$prod" = 1 ]; then
  : "${ENV_PROD:=$aqui/../produccion/.env.prod}"
  [ -f "$ENV_PROD" ] || { echo "No encuentro $ENV_PROD (variable ENV_PROD)" >&2; exit 1; }
  set -a; . "$ENV_PROD"; set +a
  echo "ATENCIÓN: esto REEMPLAZA los datos de la base '$POSTGRES_DB' del servidor con el respaldo $nombre."
  # La confirmación se escribe en la terminal; CONFIRMACION=RESTAURAR la da por escrito (simulacros y scripts).
  c="${CONFIRMACION:-}"
  [ -n "$c" ] || read -r -p "Escribe RESTAURAR para continuar: " c </dev/tty
  [ "$c" = RESTAURAR ] || { echo "Cancelado."; exit 1; }
  echo "Detén antes el backend (docker compose stop backend) para que nadie escriba durante la restauración."
  red="${RED_DATOS:-nutrisaas_datos}"; host="${HOST_DB:-db}"; usuario="$POSTGRES_USER"; clave="$POSTGRES_PASSWORD"; bd="$POSTGRES_DB"
else
  red="restauracion-$$"; contenedor="nutrisaas-restauracion"
  clave=$(head -c 24 /dev/urandom | base64 | tr -d '/+='); usuario=restaurar; bd=restaurada; host="$contenedor"
  docker network create --internal "$red" >/dev/null
  limpiar() { [ "$conservar" = 1 ] || { docker rm -f "$contenedor" >/dev/null 2>&1 || true; docker network rm "$red" >/dev/null 2>&1 || true; }; }
  trap limpiar EXIT
  docker rm -f "$contenedor" >/dev/null 2>&1 || true
  docker run -d --name "$contenedor" --network "$red" \
    -e POSTGRES_USER="$usuario" -e POSTGRES_PASSWORD="$clave" -e POSTGRES_DB="$bd" "$PG_IMAGEN" >/dev/null
  echo "Esperando al PostgreSQL temporal…"
  for _ in $(seq 1 60); do
    docker exec "$contenedor" pg_isready -U "$usuario" -d "$bd" >/dev/null 2>&1 && break; sleep 1
  done
  sleep 2
fi

docker run --rm -i --network "$red" -v "$dir":/entrada:ro \
  -e PGHOST="$host" -e PGUSER="$usuario" -e PGPASSWORD="$clave" -e PGDATABASE="$bd" \
  --entrypoint restaurar-interno.sh "$IMAGEN" "$nombre" <&3
echo "Tiempo total: $(( $(date +%s) - inicio )) s"
[ "$prod" = 1 ] && echo "Listo. Arranca el backend de nuevo: docker compose --env-file .env.prod -f docker-compose.prod.yml start backend" || true
[ "$conservar" = 1 ] && echo "Contenedor conservado: nutrisaas-restauracion (usuario $usuario, base $bd). Bórralo con: docker rm -f nutrisaas-restauracion && docker network rm $red" || true

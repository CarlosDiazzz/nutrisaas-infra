#!/usr/bin/env bash
# Despliega una versión de NutriSaaS en el servidor y, si algo falla, vuelve a la anterior.
#
#   ./desplegar.sh v1.0.0            (desde /opt/nutrisaas, como el usuario "despliegue")
#
# Pasos: 1) respaldo previo (por si la versión trae migraciones de Flyway)  2) fija las etiquetas de las imágenes
# en .env.prod  3) pull + up -d  4) espera a /api/actuator/health = UP  5) prueba de humo (login de un usuario de humo)
# Si 3, 4 o 5 fallan: restaura las etiquetas anteriores, levanta esa versión y termina con código 1.
#
# Variables opcionales:
#   DIR_DESPLIEGUE  carpeta con docker-compose.prod.yml y .env.prod (por defecto /opt/nutrisaas)
#   SMOKE_USUARIO / SMOKE_CLAVE   usuario de humo (sin datos clínicos). Sin ellos se omite la prueba de humo.
#   ESPERA_SALUD    segundos máximos para que el backend esté UP (por defecto 180)
#   CURL_OPCIONES   p. ej. "-k" para el ensayo local con certificado interno
#   OMITIR_PULL=1   no hacer pull (solo pruebas locales con imágenes ya construidas)
# NOTA: si la versión nueva ya aplicó migraciones de Flyway, volver a la imagen anterior NO deshace el esquema; en ese
# caso se restaura el respaldo previo (docs/operacion/respaldos.md).
set -euo pipefail

VERSION="${1:-}"
[[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$ ]] \
  || { echo "Uso: $0 vX.Y.Z (por ejemplo v1.0.0 o v1.0.0-rc.1)" >&2; exit 2; }

DIR="${DIR_DESPLIEGUE:-/opt/nutrisaas}"
ESPERA="${ESPERA_SALUD:-180}"
CURL_OPC="${CURL_OPCIONES:-}"
cd "$DIR"
ENV_PROD=.env.prod
[[ -f "$ENV_PROD" ]] || { echo "No existe $DIR/$ENV_PROD" >&2; exit 2; }
COMPOSE=(docker compose --env-file "$ENV_PROD" -f docker-compose.prod.yml)

valor() { grep -E "^$1=" "$ENV_PROD" | tail -1 | cut -d= -f2-; }
fijar() { # fijar NOMBRE VALOR
  if grep -qE "^$1=" "$ENV_PROD"; then sed -i "s|^$1=.*|$1=$2|" "$ENV_PROD"; else echo "$1=$2" >> "$ENV_PROD"; fi
}
fijar_version() { for v in BACKEND_TAG WEB_TAG RESPALDO_TAG; do fijar "$v" "$1"; done; }

ANTERIOR_BACKEND="$(valor BACKEND_TAG)"; ANTERIOR_WEB="$(valor WEB_TAG)"; ANTERIOR_RESPALDO="$(valor RESPALDO_TAG)"
ORIGEN="$(valor ORIGEN_PUBLICO)"; [[ -n "$ORIGEN" ]] || ORIGEN="https://$(valor DOMINIO)"

esperar_salud() {
  local limite=$((SECONDS + ESPERA))
  while (( SECONDS < limite )); do
    # shellcheck disable=SC2086
    if curl -fsS $CURL_OPC --max-time 5 "$ORIGEN/api/actuator/health" 2>/dev/null | grep -q '"status":"UP"'; then return 0; fi
    sleep 3
  done
  return 1
}

prueba_de_humo() {
  if [[ -z "${SMOKE_USUARIO:-}" || -z "${SMOKE_CLAVE:-}" ]]; then
    echo "AVISO: sin SMOKE_USUARIO/SMOKE_CLAVE; se omite la prueba de humo." >&2; return 0
  fi
  local cuerpo codigo
  cuerpo="$(jq -cn --arg e "$SMOKE_USUARIO" --arg p "$SMOKE_CLAVE" '{email:$e,password:$p}' 2>/dev/null \
    || printf '{"email":"%s","password":"%s"}' "$SMOKE_USUARIO" "$SMOKE_CLAVE")"
  # shellcheck disable=SC2086
  codigo="$(curl -sS $CURL_OPC -o /dev/null -w '%{http_code}' --max-time 15 -X POST "$ORIGEN/api/auth/login" \
    -H 'Content-Type: application/json' -d "$cuerpo")" || codigo=000
  [[ "$codigo" == 200 ]] && { echo "Prueba de humo: login correcto (200)"; return 0; }
  echo "Prueba de humo FALLÓ: el login respondió $codigo" >&2; return 1
}

revertir() {
  echo "==> Falló el despliegue de $VERSION. Volviendo a la versión anterior (backend $ANTERIOR_BACKEND, web $ANTERIOR_WEB)…" >&2
  fijar BACKEND_TAG "$ANTERIOR_BACKEND"; fijar WEB_TAG "$ANTERIOR_WEB"; fijar RESPALDO_TAG "$ANTERIOR_RESPALDO"
  [[ "${OMITIR_PULL:-0}" == 1 ]] || "${COMPOSE[@]}" pull -q || true
  "${COMPOSE[@]}" up -d --remove-orphans
  if esperar_salud; then echo "==> Versión anterior restaurada y sana." >&2; else echo "==> ¡La versión anterior TAMPOCO responde! Revisa los registros." >&2; fi
}

echo "==> Desplegando $VERSION (anterior: backend ${ANTERIOR_BACKEND:-ninguna}, web ${ANTERIOR_WEB:-ninguna})"

# 1) Respaldo previo. Si el servicio ya corre y el respaldo falla, NO se despliega (todavía no se tocó nada).
if [[ -n "$("${COMPOSE[@]}" ps -q respaldo 2>/dev/null)" ]]; then
  echo "==> Respaldo previo al despliegue"
  "${COMPOSE[@]}" exec -T respaldo respaldar.sh || { echo "El respaldo previo falló: no se despliega." >&2; exit 1; }
else
  echo "==> (primer despliegue: aún no hay servicio de respaldo)"
fi

# 2-3) Nueva versión.
fijar_version "$VERSION"
if ! { { [[ "${OMITIR_PULL:-0}" == 1 ]] || "${COMPOSE[@]}" pull -q; } && "${COMPOSE[@]}" up -d --remove-orphans; }; then
  revertir; exit 1
fi

# 4-5) Salud y prueba de humo.
echo "==> Esperando a $ORIGEN/api/actuator/health (máx. ${ESPERA}s)"
if ! esperar_salud; then echo "El backend no llegó a UP." >&2; revertir; exit 1; fi
if ! prueba_de_humo; then revertir; exit 1; fi

echo "==> Despliegue de $VERSION correcto."
"${COMPOSE[@]}" ps

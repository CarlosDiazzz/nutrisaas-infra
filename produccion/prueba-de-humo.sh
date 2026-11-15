#!/usr/bin/env bash
# Prueba de humo de un despliegue: SOLO LECTURA más el login de un usuario de humo (sin datos clínicos). No escribe nada.
#
#   ORIGEN=https://app.tudominio.mx SMOKE_USUARIO=... SMOKE_CLAVE=... ./prueba-de-humo.sh
#
# Comprueba: la web carga; /api/actuator/health = UP; encabezados de seguridad; Swagger y el actuator de más cerrados;
# y, si hay usuario de humo, que el login responde 200 y una lectura autenticada (lista de pacientes) responde 200.
# Variables: ORIGEN (obligatoria), SMOKE_USUARIO / SMOKE_CLAVE (opcionales), CURL_OPCIONES (p. ej. "-k" en local).
# Sale con 0 si todo pasa y con 1 si algo falla, listando cada fallo.
set -uo pipefail

ORIGEN="${ORIGEN:?Define ORIGEN (https://...)}"
ORIGEN="${ORIGEN%/}"
CURL_OPC="${CURL_OPCIONES:-}"
fallos=0
ok()  { printf '  ✓ %s\n' "$1"; }
mal() { printf '  ✗ %s\n' "$1" >&2; fallos=$((fallos + 1)); }

# shellcheck disable=SC2086
codigo() { curl -sS $CURL_OPC -o /dev/null -w '%{http_code}' --max-time 15 "$@" 2>/dev/null || echo 000; }
# shellcheck disable=SC2086
cuerpo() { curl -sS $CURL_OPC --max-time 15 "$@" 2>/dev/null || true; }

echo "Prueba de humo en $ORIGEN"

[[ "$(codigo "$ORIGEN/")" == 200 ]] && ok "la web carga (200)" || mal "la web no responde 200 en /"
cuerpo "$ORIGEN/" | grep -q 'id="root"' && ok "la web trae la aplicación (#root)" || mal "la página de inicio no contiene la aplicación"

cuerpo "$ORIGEN/api/actuator/health" | grep -q '"status":"UP"' && ok "/api/actuator/health = UP" || mal "/api/actuator/health no está UP"

cabeceras="$(cuerpo -I "$ORIGEN/")"
if [[ "$ORIGEN" == https://* ]]; then
  grep -qi '^strict-transport-security:' <<<"$cabeceras" && ok "HSTS presente" || mal "falta el encabezado Strict-Transport-Security"
fi
grep -qi '^content-security-policy:' <<<"$cabeceras" && ok "CSP presente" || mal "falta el encabezado Content-Security-Policy"
grep -qi '^x-content-type-options: *nosniff' <<<"$cabeceras" && ok "nosniff presente" || mal "falta X-Content-Type-Options: nosniff"

for ruta in /api/actuator/env /api/swagger-ui/index.html /api/v3/api-docs; do
  [[ "$(codigo "$ORIGEN$ruta")" == 404 ]] && ok "$ruta cerrado (404)" || mal "$ruta debería responder 404"
done

if [[ -n "${SMOKE_USUARIO:-}" && -n "${SMOKE_CLAVE:-}" ]]; then
  datos="$(jq -cn --arg e "$SMOKE_USUARIO" --arg p "$SMOKE_CLAVE" '{email:$e,password:$p}')"
  # shellcheck disable=SC2086
  respuesta="$(curl -sS $CURL_OPC --max-time 15 -w '\n%{http_code}' -X POST "$ORIGEN/api/auth/login" -H 'Content-Type: application/json' -d "$datos" 2>/dev/null || printf '\n000')"
  estado="${respuesta##*$'\n'}"
  token="$(jq -r '.tokenAcceso // empty' <<<"${respuesta%$'\n'*}" 2>/dev/null)"
  if [[ "$estado" == 200 && -n "$token" ]]; then
    ok "login del usuario de humo (200)"
    [[ "$(codigo -H "Authorization: Bearer $token" "$ORIGEN/api/pacientes?size=1")" == 200 ]] \
      && ok "lectura autenticada: lista de pacientes (200)" || mal "la lista de pacientes no respondió 200"
  else
    mal "el login del usuario de humo respondió $estado"
  fi
else
  echo "  - sin SMOKE_USUARIO/SMOKE_CLAVE: se omite el login (AVISO: la prueba queda incompleta)" >&2
fi

if (( fallos > 0 )); then echo "Prueba de humo FALLÓ ($fallos)." >&2; exit 1; fi
echo "Prueba de humo correcta."

#!/usr/bin/env bash
# Siembra en el stack local la serie de peso de Ana López Ruiz de los valores de prueba del Sprint 3, desplazada
# para que termine hoy: 3 consultas del nutriólogo (con fecha pasada, por SQL) y 9 registros de la paciente
# (por la API móvil). Es idempotente: si Ana ya tiene registros propios, no hace nada.
#
# Uso: scripts/sembrar-progreso-demo.sh [API_URL] [CORREO_PACIENTE] [CONTRASENA_PACIENTE]
#   Por defecto: http://localhost:8082 y la cuenta de Ana (ana.lopez@correo.mx / Ana-nutrisaas-2027).
# Requisitos: curl, jq, y el stack local en marcha (docker-compose.local.yml) con Ana ya activada en la app.
set -euo pipefail

API="${1:-http://localhost:8082}"
CORREO="${2:-ana.lopez@correo.mx}"
CONTRASENA="${3:-Ana-nutrisaas-2027}"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"

TOKEN="$(curl -sf -X POST "$API/api/auth/movil/login" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$CORREO\",\"password\":\"$CONTRASENA\"}" | jq -r .accessToken)"
PACIENTE="$(curl -sf "$API/api/paciente/yo" -H "Authorization: Bearer $TOKEN" | jq -r .paciente.id)"

PROPIOS="$(curl -sf "$API/api/paciente/progreso?rango=TODO" -H "Authorization: Bearer $TOKEN" \
  | jq '[.puntos[] | select(.origen == "PACIENTE")] | length')"
if [ "$PROPIOS" -gt 0 ]; then
  echo "Ana (id $PACIENTE) ya tiene $PROPIOS registros propios; no se siembra nada."
  exit 0
fi

# Días antes de hoy de cada punto (14/12/2026 … 15/03/2027 = 91 … 0 días) y su peso.
# Registros de la paciente: la ventana de la API es de 90 días. Consultas: sin límite.
REGISTROS=("83 72.0" "69 71.2" "62 70.6" "49 69.8" "42 69.4" "35 69.0" "21 68.2" "7 67.6" "0 67.3")
CONSULTAS=("91 72.4" "56 70.1" "28 68.5")

for registro in "${REGISTROS[@]}"; do
  read -r dias peso <<<"$registro"
  fecha="$(date -d "-$dias days" +%F)"
  cuerpo="{\"pesoKg\":$peso}"
  [ "$dias" -eq 0 ] && cuerpo="{\"pesoKg\":$peso,\"cinturaCm\":78.0,\"notas\":\"Me sentí con más energía\"}"
  curl -sf -X PUT "$API/api/paciente/registros/$fecha" -H "Authorization: Bearer $TOKEN" \
    -H 'Content-Type: application/json' -d "$cuerpo" >/dev/null
done

# Las consultas llevan la fecha de creación de la base: se registran con SQL para poder fecharlas en el pasado.
set -a
# shellcheck disable=SC1091
source "$RAIZ/.env"
set +a
SQL=""
for consulta in "${CONSULTAS[@]}"; do
  read -r dias peso <<<"$consulta"
  SQL+="WITH c AS (INSERT INTO consultas (consultorio_id, paciente_id, nutriologo_id, fecha)
         SELECT consultorio_id, id, (SELECT usuario_id FROM nutriologos WHERE consultorio_id = p.consultorio_id AND es_responsable LIMIT 1),
                (now() - interval '$dias days')
         FROM pacientes p WHERE id = $PACIENTE RETURNING id, consultorio_id)
       INSERT INTO mediciones (consulta_id, consultorio_id, peso_kg, talla_cm) SELECT id, consultorio_id, $peso, 162 FROM c;"
done
(cd "$RAIZ" && docker compose -f docker-compose.yml -f docker-compose.local.yml exec -T db \
  psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -q -c "$SQL")

echo "Listo: 9 registros de la paciente y 3 consultas sembrados para Ana (id $PACIENTE)."

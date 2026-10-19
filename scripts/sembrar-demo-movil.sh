#!/usr/bin/env bash
# Siembra en el stack local los datos que la app móvil muestra en el inicio de Ana López Ruiz:
# teléfono y dirección del consultorio, una cita en 3 días a las 10:00 y un plan vigente de 1,600 kcal
# con menú todos los días. Es idempotente: si Ana ya tiene un plan vigente, no crea otro.
#
# Uso: scripts/sembrar-demo-movil.sh [API_URL] [CORREO_NUTRIOLOGO] [CONTRASENA] [CORREO_PACIENTE_A_BUSCAR]
#   Por defecto: http://localhost:8082, la cuenta demo (demo@nutrisalud.mx) y la paciente «Ana».
# Requisitos: curl, jq y el stack local en marcha (docker-compose.local.yml).
set -euo pipefail

API="${1:-http://localhost:8082}"
CORREO="${2:-demo@nutrisalud.mx}"
CONTRASENA="${3:-Demo-nutrisaas-2027}"
BUSQUEDA="${4:-Ana}"

llamar() { # método ruta [cuerpo]
  local metodo="$1" ruta="$2" cuerpo="${3:-}"
  if [ -n "$cuerpo" ]; then
    curl -sf -X "$metodo" "$API$ruta" -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' -d "$cuerpo"
  else
    curl -sf -X "$metodo" "$API$ruta" -H "Authorization: Bearer $TOKEN"
  fi
}

TOKEN="$(curl -sf -X POST "$API/api/auth/login" -H 'Content-Type: application/json' \
  -d "{\"email\":\"$CORREO\",\"password\":\"$CONTRASENA\"}" | jq -r .tokenAcceso)"

ANA="$(llamar GET "/api/pacientes?q=$BUSQUEDA&size=1" | jq -r '.contenido[0].id')"
[ "$ANA" != "null" ] || { echo "No encontré a la paciente «$BUSQUEDA»" >&2; exit 1; }

if llamar GET "/api/pacientes/$ANA/planes" | jq -e 'any(.[]; .estado == "VIGENTE")' >/dev/null; then
  echo "Ana (id $ANA) ya tiene un plan vigente; no se crea otro."
else
  # Consultorio con teléfono y dirección (el perfil de la app los muestra).
  CONSULTORIO="$(llamar GET /api/consultorio)"
  llamar PUT /api/consultorio "$(jq -c '{nombre, zonaHoraria, telefono: "9511002030",
    direccion: "Calle Macedonio Alcalá 100, Centro, Oaxaca de Juárez"}' <<<"$CONSULTORIO")" >/dev/null

  # Cita dentro de 3 días a las 10:00 (16:00 UTC en Oaxaca).
  FECHA="$(date -u -d '+3 days' +%F)"
  llamar POST /api/citas "{\"pacienteId\":$ANA,\"inicio\":\"${FECHA}T16:00:00Z\",\"fin\":\"${FECHA}T16:45:00Z\",\"motivo\":\"Seguimiento\"}" >/dev/null || \
    echo "No se pudo crear la cita (¿ya hay otra a esa hora?); se continúa."

  GRUPOS="$(llamar GET /api/catalogo/grupos)"
  subgrupo() { jq -r --arg n "$1" '[.[].subgrupos[] | select(.nombre == $n)][0].id' <<<"$GRUPOS"; }
  alimento() { llamar GET "/api/catalogo/alimentos?q=$(jq -rn --arg q "$1" '$q|@uri')&size=50" \
    | jq -r --arg n "$1" '[.contenido[] | select(.nombre == $n)][0].id'; }

  PLAN="$(llamar POST "/api/pacientes/$ANA/planes" '{"nombre":"Plan de demostración"}' | jq -r .id)"
  llamar PUT "/api/planes/$PLAN" '{"nombre":"Plan de demostración","formulaGeb":"MIFFLIN_ST_JEOR","factorActividad":1.55,"kcalObjetivo":1600,"proteinaPct":20,"lipidosPct":30}' >/dev/null

  # Distribución de la pantalla (1,607.5 kcal): tiempo → equivalentes por subgrupo.
  CELDAS="$(jq -cn \
    --argjson verduras "$(subgrupo 'Verduras')" --argjson frutas "$(subgrupo 'Frutas')" \
    --argjson cereales "$(subgrupo 'Cereales sin grasa')" --argjson leguminosas "$(subgrupo 'Leguminosas')" \
    --argjson aoa "$(subgrupo 'Muy bajo aporte de grasa')" --argjson leche "$(subgrupo 'Leche descremada')" \
    --argjson aceites "$(subgrupo 'Aceites y grasas sin proteína')" \
    '[ {t:"DESAYUNO",s:$verduras,e:1},{t:"DESAYUNO",s:$frutas,e:1},{t:"DESAYUNO",s:$cereales,e:2},
       {t:"DESAYUNO",s:$leche,e:1},{t:"DESAYUNO",s:$aceites,e:1},
       {t:"COLACION_MATUTINA",s:$frutas,e:1},
       {t:"COMIDA",s:$verduras,e:2},{t:"COMIDA",s:$cereales,e:3},{t:"COMIDA",s:$leguminosas,e:1},
       {t:"COMIDA",s:$aoa,e:2},{t:"COMIDA",s:$aceites,e:2},
       {t:"COLACION_VESPERTINA",s:$leche,e:0.5},
       {t:"CENA",s:$verduras,e:1},{t:"CENA",s:$cereales,e:2},{t:"CENA",s:$aoa,e:1},{t:"CENA",s:$aceites,e:2} ]
     | map({tiempoComida:.t, subgrupoId:.s, equivalentes:.e}) | {celdas: .}')"
  llamar PUT "/api/planes/$PLAN/distribucion" "$CELDAS" >/dev/null

  # Menú del lunes, copiado a los demás días.
  ELEMENTOS="$(jq -cn \
    --argjson huevo "$(alimento 'Huevo entero')" --argjson tortilla "$(alimento 'Tortilla de maíz')" \
    --argjson jitomate "$(alimento 'Jitomate')" --argjson papaya "$(alimento 'Papaya picada')" \
    --argjson leche "$(alimento 'Leche descremada')" --argjson manzana "$(alimento 'Manzana')" \
    --argjson almendras "$(alimento 'Almendras')" --argjson pollo "$(alimento 'Pechuga de pollo sin piel')" \
    --argjson frijoles "$(alimento 'Frijoles cocidos')" --argjson brocoli "$(alimento 'Brócoli cocido')" \
    --argjson aguacate "$(alimento 'Aguacate')" --argjson atun "$(alimento 'Atún en agua')" \
    '[ {t:"DESAYUNO",a:$huevo,e:1},{t:"DESAYUNO",a:$tortilla,e:2},{t:"DESAYUNO",a:$jitomate,e:1},
       {t:"DESAYUNO",a:$papaya,e:1},{t:"DESAYUNO",a:$leche,e:1},
       {t:"COLACION_MATUTINA",a:$manzana,e:1},{t:"COLACION_MATUTINA",a:$almendras,e:1},
       {t:"COMIDA",a:$pollo,e:2},{t:"COMIDA",a:$frijoles,e:1},{t:"COMIDA",a:$tortilla,e:3},
       {t:"COMIDA",a:$brocoli,e:2},{t:"COMIDA",a:$aguacate,e:1},
       {t:"CENA",a:$atun,e:1},{t:"CENA",a:$tortilla,e:2} ]
     | map({diaSemana:1, tiempoComida:.t, alimentoId:.a, equivalentes:.e}) | {elementos: .}')"
  llamar PUT "/api/planes/$PLAN/menu" "$ELEMENTOS" >/dev/null
  llamar POST "/api/planes/$PLAN/copiar-dia" '{"origen":1,"destinos":[2,3,4,5,6,7]}' >/dev/null
  llamar POST "/api/planes/$PLAN/activar" "{\"desde\":\"$(date +%F)\"}" >/dev/null
  echo "Listo: plan vigente $PLAN y cita para Ana (id $ANA)."
fi

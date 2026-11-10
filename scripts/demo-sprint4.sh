#!/usr/bin/env bash
# Datos de demostración del Sprint 4 en el stack LOCAL: los seis consultorios de la tabla de valores de prueba
# (planes, periodos, estado y pacientes activos) con «hoy» = 08/11/2026. Es idempotente.
#
#   NutriSalud (la cuenta demo)  Profesional  al corriente          142 pacientes
#   Nutrición Integral Mitla     Profesional  prueba por vencer      18
#   Consultorio Vida Sana        Básico       por vencer             30
#   Clínica Alimenta             Clínica      al corriente          388
#   NutriFit Huatulco            Profesional  vencida                96
#   Bienestar Etla               Básico       suspendido             12
#
# Los consultorios nuevos se registran por la API y se ajustan por SQL; los pacientes de relleno solo cuentan para
# los límites del plan. Todas las cuentas usan la misma contraseña de demostración. Si ya existe un administrador
# (HU-29), también registra los pagos del historial de cada consultorio.
#
# NUNCA lo ejecutes contra producción: crea cuentas con una contraseña conocida y fecha los periodos en 2026.
#
# Uso: scripts/demo-sprint4.sh [API_URL]
# Requisitos: curl, jq, el stack local en marcha (docker-compose.local.yml) con el backend del Sprint 4 y la cuenta
#             demo@nutrisalud.mx (Laura Méndez Torres, consultorio NutriSalud).
set -euo pipefail

API="${1:-http://localhost:8082}"
CONTRASENA="Demo-nutrisaas-2027"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
set -a
# shellcheck disable=SC1091
source "$RAIZ/.env"
set +a

sql() {
  (cd "$RAIZ" && docker compose -f docker-compose.yml -f docker-compose.local.yml exec -T db \
    psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -q -At "$@")
}

# registrar NOMBRE_CONSULTORIO CORREO NOMBRE APELLIDO → id del consultorio (lo registra si no existe)
registrar() {
  local existente
  existente="$(sql -c "SELECT n.consultorio_id FROM nutriologos n JOIN usuarios u ON u.id = n.usuario_id WHERE u.email = '$2'")"
  if [ -n "$existente" ]; then echo "$existente"; return; fi
  curl -fsS -X POST "$API/api/auth/registro" -H 'Content-Type: application/json' \
    -d "$(jq -cn --arg c "$1" --arg e "$2" --arg n "$3" --arg a "$4" --arg p "$CONTRASENA" \
      '{consultorio:$c, email:$e, nombre:$n, primerApellido:$a, password:$p}')" >/dev/null
  sql -c "SELECT n.consultorio_id FROM nutriologos n JOIN usuarios u ON u.id = n.usuario_id WHERE u.email = '$2'"
}

# periodos ID_CONSULTORIO «PLAN|INICIO|FIN|ES_PRUEBA» … (fechas de 2026; sustituye todos los periodos)
periodos() {
  local id="$1"; shift
  sql -c "DELETE FROM pagos_suscripcion WHERE consultorio_id = $id; DELETE FROM suscripciones WHERE consultorio_id = $id;"
  local linea plan inicio fin prueba
  for linea in "$@"; do
    IFS='|' read -r plan inicio fin prueba <<<"$linea"
    sql -c "INSERT INTO suscripciones (consultorio_id, plan_id, es_prueba, precio_mensual, fecha_inicio, fecha_fin)
            SELECT $id, id, $prueba, CASE WHEN $prueba THEN 0 ELSE precio_mensual END, '2026-$inicio', '2026-$fin'
            FROM planes_suscripcion WHERE nombre = '$plan'"
  done
}

# rellenar ID_CONSULTORIO TOTAL → deja exactamente TOTAL pacientes activos agregando pacientes de relleno
rellenar() {
  local id="$1" total="$2" activos
  activos="$(sql -c "SELECT count(*) FROM pacientes WHERE consultorio_id = $id AND fecha_baja IS NULL")"
  if [ "$activos" -lt "$total" ]; then
    sql -c "INSERT INTO pacientes (consultorio_id, nombre, primer_apellido, fecha_nacimiento, sexo)
            SELECT $id, 'Relleno ' || g, 'Zavala', DATE '1990-01-01', 'F' FROM generate_series(1, $((total - activos))) g"
  fi
}

# nutriologos ID_CONSULTORIO TOTAL → deja TOTAL nutriólogos agregando colegas sin acceso (solo cuentan en el panel)
nutriologos() {
  local id="$1" total="$2" actuales
  actuales="$(sql -c "SELECT count(*) FROM nutriologos WHERE consultorio_id = $id")"
  while [ "$actuales" -lt "$total" ]; do
    actuales=$((actuales + 1))
    sql -c "WITH u AS (
              INSERT INTO usuarios (email, password_hash, rol)
              VALUES ('colega$actuales-c$id@demo.nutrisaas.mx', '{noop}sin-acceso', 'NUTRIOLOGO') RETURNING id)
            INSERT INTO nutriologos (usuario_id, consultorio_id, nombre, primer_apellido)
            SELECT id, $id, 'Colega $actuales', 'Demo' FROM u" >/dev/null
  done
}

# pago ID_CONSULTORIO INICIO MONTO REFERENCIA → liga un pago al periodo pagado que empieza en INICIO (2026-MM-DD)
pago() {
  [ -n "$ADMIN" ] || return 0
  sql -c "INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, referencia, pagado_el, registrado_por)
          SELECT $1, id, $3, 'TRANSFERENCIA', '$4', fecha_inicio - 3, $ADMIN
          FROM suscripciones WHERE consultorio_id = $1 AND fecha_inicio = '2026-$2' AND NOT es_prueba AND cancelada_en IS NULL
          ON CONFLICT DO NOTHING"
}

# paciente_real ID_CONSULTORIO NOMBRE APELLIDO1 APELLIDO2 NACIMIENTO → por SQL, para que existan aunque el consultorio esté vencido
paciente_real() {
  sql -c "INSERT INTO pacientes (consultorio_id, nombre, primer_apellido, segundo_apellido, fecha_nacimiento, sexo, telefono)
          SELECT $1, '$2', '$3', '$4', '$5', 'F', '9511234567'
          WHERE NOT EXISTS (SELECT 1 FROM pacientes WHERE consultorio_id = $1 AND nombre = '$2' AND primer_apellido = '$3')"
}

ADMIN="$(sql -c "SELECT usuario_id FROM administradores ORDER BY usuario_id LIMIT 1")"
[ -n "$ADMIN" ] || echo "(Aún no hay administrador: se omiten los pagos del historial. Mira docs/administrador.md.)"

echo "NutriSalud…"
NUTRISALUD="$(sql -c "SELECT n.consultorio_id FROM nutriologos n JOIN usuarios u ON u.id = n.usuario_id WHERE u.email = 'demo@nutrisalud.mx'")"
[ -n "$NUTRISALUD" ] || { echo "No encontré la cuenta demo@nutrisalud.mx" >&2; exit 1; }
periodos "$NUTRISALUD" "Profesional|09-01|10-01|true" "Profesional|10-01|11-01|false" "Profesional|11-01|12-01|false"
rellenar "$NUTRISALUD" 142
nutriologos "$NUTRISALUD" 3
pago "$NUTRISALUD" 10-01 499 "SPEI 8826001"
pago "$NUTRISALUD" 11-01 499 "SPEI 8827331"

echo "Nutrición Integral Mitla…"
MITLA="$(registrar 'Nutrición Integral Mitla' mitla@demo.nutrisaas.mx Rosa Cruz)"
periodos "$MITLA" "Profesional|10-13|11-13|true"
rellenar "$MITLA" 18

echo "Consultorio Vida Sana…"
VIDA_SANA="$(registrar 'Consultorio Vida Sana' vidasana@demo.nutrisaas.mx Elena Vásquez)"
periodos "$VIDA_SANA" "Básico|10-15|11-15|false"
rellenar "$VIDA_SANA" 30
pago "$VIDA_SANA" 10-15 299 "SPEI 8824410"

echo "Clínica Alimenta…"
ALIMENTA="$(registrar 'Clínica Alimenta' alimenta@demo.nutrisaas.mx Marta Santos)"
periodos "$ALIMENTA" "Clínica|11-06|12-06|false"
rellenar "$ALIMENTA" 388
nutriologos "$ALIMENTA" 5
pago "$ALIMENTA" 11-06 899 "SPEI 8829902"

echo "NutriFit Huatulco…"
NUTRIFIT="$(registrar 'NutriFit Huatulco' nutrifit@demo.nutrisaas.mx Paula Ramos)"
paciente_real "$NUTRIFIT" Ana López Ruiz 1995-04-10
paciente_real "$NUTRIFIT" Jorge Santiago Cruz 1986-02-14
paciente_real "$NUTRIFIT" 'María Fernanda' Vásquez Díaz 1992-08-21
periodos "$NUTRIFIT" "Profesional|10-01|11-01|false"
rellenar "$NUTRIFIT" 96
nutriologos "$NUTRIFIT" 2
pago "$NUTRIFIT" 10-01 499 "SPEI 8825570"

echo "Bienestar Etla…"
ETLA="$(registrar 'Bienestar Etla' etla@demo.nutrisaas.mx Lucía Mendoza)"
periodos "$ETLA" "Básico|11-01|12-01|false"
rellenar "$ETLA" 12
pago "$ETLA" 11-01 299 "SPEI 8826123"
sql -c "UPDATE consultorios SET estado = 'SUSPENDIDO' WHERE id = $ETLA"

echo
echo "Listo. Cuentas (contraseña $CONTRASENA):"
echo "  demo@nutrisalud.mx            NutriSalud, al corriente"
echo "  mitla@demo.nutrisaas.mx       Mitla, prueba por vencer"
echo "  vidasana@demo.nutrisaas.mx    Vida Sana, por vencer, 30 de 30 pacientes"
echo "  alimenta@demo.nutrisaas.mx    Clínica Alimenta, al corriente"
echo "  nutrifit@demo.nutrisaas.mx    NutriFit, vencida (solo lectura)"
echo "  etla@demo.nutrisaas.mx        Etla, suspendido (no puede iniciar sesión)"

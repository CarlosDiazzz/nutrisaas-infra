#!/usr/bin/env bash
# Siembra tres avisos de demostración (cita, plan nuevo y recordatorio de peso) en la bandeja de Ana López Ruiz,
# por SQL: así se ve la pantalla Avisos sin esperar a los disparadores reales. No envía push.
#
# Uso: scripts/sembrar-avisos-demo.sh [CORREO_PACIENTE]   (por defecto ana.lopez@correo.mx)
# Requisitos: el stack local en marcha (docker-compose.local.yml) y Ana con cuenta en la app.
set -euo pipefail

CORREO="${1:-ana.lopez@correo.mx}"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
set -a
# shellcheck disable=SC1091
source "$RAIZ/.env"
set +a

cd "$RAIZ"
docker compose -f docker-compose.yml -f docker-compose.local.yml exec -T db \
  psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -q -v correo="$CORREO" <<'SQL'
WITH u AS (SELECT id FROM usuarios WHERE email = :'correo' AND rol = 'PACIENTE')
INSERT INTO notificaciones (usuario_id, tipo, titulo, mensaje, referencia_id, leida_en, created_at)
SELECT u.id, v.tipo, v.titulo, v.mensaje, NULL, v.leida_en, v.creada
FROM u, (VALUES
  ('CITA',     'Tu cita es mañana',            'Jueves 22 de octubre a las 10:00 con Laura Méndez en NutriSalud.',          NULL::timestamptz,            now() - interval '2 hours'),
  ('PLAN',     'Tienes un plan nuevo',         'Laura Méndez activó tu plan «Plan de demostración» desde el 19/10/2026.',   NULL::timestamptz,            now() - interval '2 days'),
  ('PROGRESO', '¿Ya te pesaste esta semana?',  'Registra tu peso para que tu nutrióloga vea tu avance.',                    now() - interval '6 days',    now() - interval '7 days')
) AS v(tipo, titulo, mensaje, leida_en, creada);
SQL
echo "Listo: 3 avisos sembrados para $CORREO."

#!/usr/bin/env bash
# Demo en un VPS con túnel de Cloudflare: lee la URL pública ACTUAL del túnel, y si cambió la guarda en .env.prod
# (ORIGEN_PUBLICO) y reinicia el backend para que acepte ese origen. Imprime la URL que debe usar el APK.
#
#   /opt/nutrisaas/actualizar-url-tunel.sh        (se ejecuta EN el servidor, como root)
#
# Si la URL cambió, el APK ya generado deja de conectar: regenéralo (ver docs/operacion/despliegue-demo-vps.md).
set -euo pipefail
cd "${DIR_DESPLIEGUE:-/opt/nutrisaas}"
TUNEL="${CONTENEDOR_TUNEL:-nutrisaas-tunel}"
COMPOSE=(docker compose --env-file .env.prod -f docker-compose.prod.yml)

nueva="$(docker logs "$TUNEL" 2>&1 | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' | tail -1 || true)"
[[ -n "$nueva" ]] || { echo "No encontré la URL en los registros de $TUNEL (¿está corriendo?)." >&2; exit 1; }
actual="$(grep -E '^ORIGEN_PUBLICO=' .env.prod | cut -d= -f2-)"

if [[ "$nueva" == "$actual" ]]; then
  echo "Sin cambios. URL pública: $nueva"
  exit 0
fi

echo "La URL cambió: $actual → $nueva"
sed -i "s|^ORIGEN_PUBLICO=.*|ORIGEN_PUBLICO=$nueva|" .env.prod
"${COMPOSE[@]}" up -d --no-build backend
echo "Backend reiniciado con el origen nuevo. URL pública: $nueva"
echo "Regenera el APK con esa URL:  EXPO_PUBLIC_API_URL=$nueva  (ver la guía)"

#!/usr/bin/env bash
# OWASP ZAP contra el stack de PRUEBAS (e2e/levantar.sh), nunca contra producción real. Dos pasadas PASIVAS:
#   1) baseline de la web (rastrea la SPA y revisa encabezados, cookies, fugas de información);
#   2) escaneo de la API con la especificación OpenAPI (modo seguro -S: sin ataques activos).
# Uso: seguridad/zap.sh      Informes en seguridad/reportes/AAAA-MM-DD_HHMMSS/ (HTML, JSON y Markdown)
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Imagen fijada por digest (la etiqueta "stable" se mueve): ZAP estable al 2026-11-15.
ZAP="ghcr.io/zaproxy/zaproxy@sha256:9624669db72f54d86c4b46a7064518bd9bf79d8c61a4c31befa9923489f328af"
# Nombre con punto (el stack de pruebas lo sirve): Java no envía SNI para «localhost» y Caddy no podría elegir certificado.
BASE="${ZAP_BASE:-https://nutrisaas.localhost:8553}"
SALIDA="$AQUI/reportes/$(date +%Y-%m-%d_%H%M%S)"
mkdir -p "$SALIDA" && chmod 777 "$SALIDA"
cp "$AQUI/openapi.json" "$SALIDA/openapi.json"

# -I: no falla por advertencias (se clasifican a mano en docs); sslAcceptAll: certificado interno de Caddy.
docker run --rm --network host --add-host nutrisaas.localhost:127.0.0.1 -v "$SALIDA":/zap/wrk:rw "$ZAP" zap-baseline.py -t "$BASE" -I \
  -r web.html -J web.json -w web.md -z "-config connection.sslAcceptAll=true" | tee "$SALIDA/web.txt" || true
docker run --rm --network host --add-host nutrisaas.localhost:127.0.0.1 -v "$SALIDA":/zap/wrk:rw "$ZAP" zap-api-scan.py -t /zap/wrk/openapi.json -f openapi \
  -O "$BASE" -S -I -r api.html -J api.json -w api.md -z "-config connection.sslAcceptAll=true" | tee "$SALIDA/api.txt" || true
echo "Informes en $SALIDA"

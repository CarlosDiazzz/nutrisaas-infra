#!/usr/bin/env bash
# Levanta el stack de USABILIDAD (proyecto nutrisaas-usab): web http://localhost:5174, API :8083, Mailpit :8026.
# Construye las imágenes desde los repos hermanos (../nutrisaas-backend y ../nutrisaas-web, en su rama develop) y usa
# secretos aleatorios guardados en usabilidad/.env.usabilidad (no se sube). Uso: usabilidad/levantar.sh
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$AQUI/.." && pwd)"
ENV="$AQUI/.env.usabilidad"

if [[ ! -f "$ENV" ]]; then
  aleatorio() { openssl rand -base64 "${1:-24}" | tr -d '/+=\n'; }
  cat > "$ENV" <<VARS
POSTGRES_USER=nutrisaas
POSTGRES_PASSWORD=$(aleatorio)
POSTGRES_DB=nutrisaas
DB_URL=jdbc:postgresql://db:5432/nutrisaas
DB_USER=nutrisaas
DB_PASSWORD=$(grep -m1 POSTGRES_PASSWORD "$ENV" 2>/dev/null | cut -d= -f2 || true)
JWT_SECRET=$(aleatorio 48)
CORS_ORIGINS=http://localhost:5174
WEB_URL=http://localhost:5174
BACKEND_PORT=8083
WEB_PUERTO=5174
MAILPIT_PUERTO=8026
VITE_API_URL=http://localhost:8083
MAIL_REMITENTE=no-responder@nutrisaas.local
VARS
  # DB_PASSWORD debe ser la misma que POSTGRES_PASSWORD.
  sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD=$(grep -m1 '^POSTGRES_PASSWORD=' "$ENV" | cut -d= -f2)|" "$ENV"
  chmod 600 "$ENV"
fi

docker compose -p nutrisaas-usab --env-file "$ENV" \
  -f "$RAIZ/docker-compose.yml" -f "$RAIZ/docker-compose.local.yml" -f "$AQUI/docker-compose.usabilidad.yml" \
  up -d --build --wait --wait-timeout 300
echo "Listo: web http://localhost:5174 · API http://localhost:8083 · correos http://localhost:8026"

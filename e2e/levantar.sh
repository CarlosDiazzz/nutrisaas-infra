#!/usr/bin/env bash
# Levanta el stack de producción en local para las pruebas E2E (proyecto "nutrisaas-e2e", puertos 8553/8090/8026) con
# secretos aleatorios de usar y tirar. Construye las imágenes desde los repos hermanos (../../nutrisaas-backend y
# ../../nutrisaas-web). Uso: e2e/levantar.sh   (repite sin problema: reutiliza .env.e2e)
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV="$AQUI/.env.e2e"

if [[ ! -f "$ENV" ]]; then
  aleatorio() { openssl rand -base64 "${1:-24}" | tr -d '/+=\n'; }
  cat > "$ENV" <<VARS
# Caddy sirve los dos nombres: «localhost» (navegador) y un nombre con punto para ZAP, porque Java no envía SNI para
# nombres sin punto y Caddy, sin SNI, no sabe qué certificado usar (fatal alert: internal_error).
DOMINIO=localhost, nutrisaas.localhost
CORREO_ACME=e2e@nutrisaas.test
HTTP_PUERTO=8090
HTTPS_PUERTO=8553
ORIGEN_PUBLICO=https://localhost:8553
BACKEND_TAG=e2e
WEB_TAG=e2e
RESPALDO_TAG=e2e
POSTGRES_USER=nutrisaas
POSTGRES_PASSWORD=$(aleatorio)
POSTGRES_DB=nutrisaas
JWT_SECRET=$(aleatorio 48)
SMTP_HOST=mailpit
SMTP_USER=e2e
SMTP_PASSWORD=$(aleatorio)
MAIL_REMITENTE=no-responder@nutrisaas.test
SOPORTE_CORREO=soporte@nutrisaas.test
PAGOS_CORREO=pagos@nutrisaas.test
PAGOS_INSTRUCCIONES=Transfiere a la CLABE de prueba y envía el comprobante.
NUTRISAAS_ADMIN_EMAIL=admin@e2e.nutrisaas.test
NUTRISAAS_ADMIN_PASSWORD=Admin-e2e-$(aleatorio 12)
NUTRISAAS_ADMIN_NOMBRE=Administración E2E
AGE_LLAVE_PUBLICA=age146lyjwndlsau3cyswcrg262he3wfn6slt8l3f52j2qwp4we2f5ds4gadek
RESPALDO_DESTINO=/externo
VARS
  chmod 600 "$ENV"
fi

COMPOSE=(docker compose -p nutrisaas-e2e --env-file "$ENV"
  -f "$AQUI/../produccion/docker-compose.prod.yml"
  -f "$AQUI/../produccion/docker-compose.ensayo.yml"
  -f "$AQUI/docker-compose.e2e.yml")
"${COMPOSE[@]}" up -d --build --wait --wait-timeout 300
echo "Stack listo: https://localhost:8553 (Mailpit http://localhost:8026). Pruebas: cd e2e && npx playwright test"

# NutriSaaS Infra

Docker Compose, Nginx, scripts y variables de entorno para desplegar NutriSaaS (PostgreSQL + backend + web).

@CONVENCIONES.md

## Comandos

- Validar compose: `docker compose -f docker-compose.yml -f docker-compose.local.yml config` (necesita un `.env`)
- Levantar con imágenes publicadas: `docker compose up -d`
- Levantar construyendo local: `docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --build`
- No hay lint, pruebas ni build propios.

## NUNCA hagas

- Subir `.env`
- Usar `latest` en imágenes
- Exponer el puerto de Postgres en producción
- Poner secretos en `docker-compose.yml`

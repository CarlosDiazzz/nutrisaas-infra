# NutriSaaS — Infraestructura

Docker Compose para levantar NutriSaaS completo (PostgreSQL + backend + web) de NutriSaaS (proyecto escolar ITO, Scrum).

Reglas de infraestructura: [CONVENCIONES.md](CONVENCIONES.md).

## Requisitos

- Docker y Docker Compose v2
- Para el modo local, los repos hermanos clonados junto a este: `../nutrisaas-backend` y `../nutrisaas-web`

## Configuración

```bash
cp .env.example .env
```

Completa todos los valores de `.env` (nunca se sube). `DB_USER`/`DB_PASSWORD` deben coincidir con `POSTGRES_USER`/`POSTGRES_PASSWORD`, y `DB_URL` debe apuntar a `db` y a tu `POSTGRES_DB`.

## Levantar todo

**Sin override** (imágenes publicadas en `ghcr.io/carlosdiazzz`, etiqueta `develop` por defecto):

```bash
docker compose up -d
```

Usa otra versión con `BACKEND_TAG` / `WEB_TAG` en `.env`. Si las imágenes son privadas: `docker login ghcr.io`.

**Con override local** (construye desde el código de los repos hermanos):

```bash
docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --build
```

## Accesos

- Web: <http://localhost:5173>
- Backend: <http://localhost:8080> (salud en `/actuator/health`)
- La base de datos no expone puertos al host.

## Apagar

```bash
docker compose down        # conserva los datos
docker compose down -v     # BORRA el volumen de la base de datos
```

## Ramas

`main` (producción) · `develop` (integración) · `feature/HU-xx-descripcion-corta` · `fix/HU-xx-descripcion`.
Todo cambio de infraestructura requiere la revisión del Scrum Master (CODEOWNERS).

## Producción

La configuración de producción (Caddy con HTTPS, backend, base de datos en red interna y respaldos) vive en
[`produccion/`](produccion/README.md).

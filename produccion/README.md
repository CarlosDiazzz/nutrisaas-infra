# Producción (HU-33 y sección 4C)

Una máquina Linux con Docker Compose: **Caddy** (HTTPS automático, la web compilada y el proxy de `/api` en el mismo
dominio), el **backend**, **PostgreSQL 18** y el contenedor de **respaldos** (ver [`docs/operacion/respaldos.md`](../docs/operacion/respaldos.md)).

| Archivo | Para qué |
|---|---|
| `docker-compose.prod.yml` | Los servicios de producción. Solo Caddy publica puertos (80 y 443). |
| `Caddyfile` | HTTPS, encabezados de seguridad (CSP sin `unsafe-inline` en scripts), proxy de `/api`, salud en `/api/actuator/health`, Swagger y el resto de Actuator en 404. |
| `.env.prod.example` | Todas las variables, con su descripción y sin valores. En el servidor: `cp .env.prod.example .env.prod` y `chmod 600`. |
| `docker-compose.ensayo.yml` | Solo para el ensayo local (construye las imágenes desde los repos hermanos). |

## Redes

- `publica`: Caddy ↔ internet.
- `aplicacion`: Caddy ↔ backend. El backend tiene salida a internet (correo y búsquedas de alimentos).
- `datos` (**interna**, sin salida): backend ↔ PostgreSQL. La base de datos no publica puertos.

El backend solo confía en `X-Forwarded-For` si la conexión viene de la red de Docker (`PROXY_CONFIABLE`, por defecto
`172.16.0.0/12`); Caddy reemplaza el encabezado con la IP real de la conexión, así un cliente no puede falsearla.

## Ensayo local (dominio `localhost`)

```bash
cd produccion
cp .env.prod.example .env.ensayo        # DOMINIO=localhost, CORREO_ACME=ensayo@nutrisaas.test, BACKEND_TAG=ensayo,
                                        # WEB_TAG=ensayo, ORIGEN_PUBLICO=https://localhost:8443, HTTP_PUERTO=8088,
                                        # HTTPS_PUERTO=8443 y el resto con valores de prueba (SMTP ficticio, etc.)
docker compose --env-file .env.ensayo -f docker-compose.prod.yml -f docker-compose.ensayo.yml up -d --build
curl -k https://localhost:8443/api/actuator/health          # {"status":"UP"}
curl -k -o /dev/null -w "%{http_code}\n" https://localhost:8443/api/swagger-ui/index.html   # 404
curl -kI https://localhost:8443/                            # encabezados de seguridad
# Navegador (Playwright): la CSP no produce errores y el login con cookie Secure funciona
cd ../../nutrisaas-web && ADMIN_EMAIL=… ADMIN_PASSWORD=… node scripts/ensayo-produccion.mjs
```

Con el certificado interno de Caddy, `curl` necesita `-k`. `.env.prod` y `.env.ensayo` están en `.gitignore`.

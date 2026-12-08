# Despliegue de demostración en un VPS (7 de diciembre de 2026)

Registro de lo que **realmente** se desplegó para la entrega, cómo se hizo y cómo se opera. Es una **demo**: usa el mismo `docker-compose.prod.yml` y las mismas imágenes de producción descritas en [`despliegue.md`](despliegue.md), pero en un VPS que el equipo ya tenía y con un túnel de Cloudflare en lugar de un dominio propio. La guía de [`despliegue.md`](despliegue.md) (Azure, dominio propio y Resend) sigue siendo el camino definitivo.

## 1. Qué quedó funcionando

| Pieza | Estado |
|---|---|
| Web y API de NutriSaaS con HTTPS | Funcionando por la URL pública del túnel (la dirección actual se consulta con el comando de la sección 5) |
| Base de datos PostgreSQL 18 | En un contenedor, sin puertos publicados |
| Administrador de la plataforma | Creado al arrancar con `NUTRISAAS_ADMIN_*` (la contraseña solo vive en el `.env.prod` del servidor) |
| Cuenta de demostración | `demo@nutrisalud.mx` con datos ficticios (script `produccion/demo-vps/cargar-datos-demo.mjs`) |
| APK de Android | En Expo (ver la sección 6) |

**Comprobado por la URL pública el día del despliegue:** la web responde 200; `/api/actuator/health` responde `UP`; Swagger y `/api/actuator/env` responden 404; llegan los encabezados HSTS, CSP, `nosniff` y COOP; el login del administrador responde 200.

## 2. El servidor

| Dato | Valor |
|---|---|
| Sistema | Ubuntu 24.04 LTS, 4 CPU, 7.8 GB de RAM, 72 GB de disco |
| Software | Docker 29.4 y Compose v5.1 (ya instalados) |
| **Otro proyecto en el mismo servidor** | `casas-calenda` ocupa los puertos **80 y 443** con su propio contenedor |

Por eso **no se usó Caddy con Let's Encrypt en 80/443** y se tomaron dos decisiones de seguridad:

- **No se ejecutó `preparar-servidor.sh`.** Ese script activa `ufw` con solo 22, 80 y 443 y desactiva el acceso por contraseña de SSH: en un servidor compartido podría cortar los servicios del otro proyecto o el acceso de otras personas. El firewall del servidor sigue como estaba (inactivo).
- **Nada de `casas-calenda` se tocó.** Todo lo de NutriSaaS vive en `/opt/nutrisaas` y en contenedores y redes con el prefijo `nutrisaas`.

## 3. Cómo se desplegó (reproducible)

1. **Archivos de configuración** al servidor: `docker-compose.prod.yml`, `Caddyfile` y `.env.prod.example` a `/opt/nutrisaas` (permisos 750).
2. **Imágenes.** Se construyeron en el equipo del desarrollador desde `develop` y se copiaron **sin pasar por GHCR** (la etiqueta `v1.0.0-rc.1` no se publicó en GitHub):

   ```bash
   docker build -t ghcr.io/carlosdiazzz/nutrisaas-backend:v1.0.0-rc.1 nutrisaas-backend
   docker build --target produccion --build-arg VITE_API_URL= -t ghcr.io/carlosdiazzz/nutrisaas-web:v1.0.0-rc.1 nutrisaas-web
   docker save ghcr.io/carlosdiazzz/nutrisaas-backend:v1.0.0-rc.1 ghcr.io/carlosdiazzz/nutrisaas-web:v1.0.0-rc.1 \
     | gzip -1 | ssh root@IP 'gunzip | docker load'          # ≈ 30 s
   ```

3. **Túnel de Cloudflare** (HTTPS gratis y sin cuenta), en un contenedor con la imagen fijada por su huella (`cloudflare/cloudflared@sha256:cfe98613…`, versión 2026.12.0), que apunta al puerto interno donde escucha Caddy:

   ```bash
   docker run -d --name nutrisaas-tunel --restart unless-stopped --network host \
     cloudflare/cloudflared@sha256:cfe98613e211b393c5dd7dfd7adc4d302a16d87d7601b5f193edf343cc1e0254 \
     tunnel --no-autoupdate --url http://127.0.0.1:8088
   ```

4. **`/opt/nutrisaas/.env.prod`** (permisos 600) con secretos generados en el servidor con `openssl rand`. Valores propios de esta demo:

   | Variable | Valor | Por qué |
   |---|---|---|
   | `DOMINIO` | `:80` | Caddy atiende HTTP solo dentro del servidor; el HTTPS lo pone el túnel |
   | `HTTP_PUERTO` / `HTTPS_PUERTO` | `127.0.0.1:8088` / `127.0.0.1:8453` | Caddy solo escucha en el propio servidor, no en 80/443 |
   | `ORIGEN_PUBLICO` | la URL del túnel | El backend exige un origen `https://` (CORS y enlaces) |
   | `SMTP_*`, `MAIL_REMITENTE` | valores de relleno | El perfil `prod` exige que existan; **no hay envío de correo real** |
   | `RESPALDO_DESTINO`, `AGE_LLAVE_PUBLICA` | `/tmp/externo` y la llave pública | Solo para que el compose valide; **el servicio de respaldo no se levantó** |

5. **Arranque** (sin el servicio `respaldo`):

   ```bash
   cd /opt/nutrisaas
   docker compose --env-file .env.prod -f docker-compose.prod.yml up -d --no-build db backend caddy
   ```

6. **Datos de ejemplo.** En producción el catálogo de alimentos llega **vacío** (solo el perfil de desarrollo los carga). Se insertaron los 38 alimentos de `nutrisaas-backend/src/main/resources/db/dev/V2_1__alimentos_desarrollo.sql` (solo `INSERT INTO alimentos`), y después `node produccion/demo-vps/cargar-datos-demo.mjs https://URL` creó los pacientes, la plantilla y el plan de Ana por la API.

## 4. Limitaciones (decirlas en la entrega)

- **La URL del túnel no es permanente.** Es un «quick tunnel» gratuito: si se reinicia el contenedor del túnel o el servidor, Cloudflare asigna otra URL.
- **No hay correo real.** Las invitaciones a pacientes por email no se envían.
- **No hay respaldos activos** en este servidor (el sistema de respaldos está implementado y probado, ver [`respaldos.md`](respaldos.md), pero no se levantó aquí).
- **Sin dominio propio**, sin la calificación de securityheaders.com ni de SSL Labs, y sin firewall propio (el servidor es compartido).
- **Los alimentos son datos de ejemplo** insertados a mano; no es el catálogo SMAE.
- El perfil de ejecución es `prod`, pero el despliegue **no pasó** por el workflow `desplegar` (no hay SSH desde GitHub): se hizo a mano con los comandos de arriba.

## 5. Operación del día a día

Todo en el servidor (`ssh root@IP`), dentro de `/opt/nutrisaas`:

```bash
docker compose --env-file .env.prod -f docker-compose.prod.yml ps                     # estado
docker compose --env-file .env.prod -f docker-compose.prod.yml logs -f --tail 100 backend
docker compose --env-file .env.prod -f docker-compose.prod.yml restart backend
```

### La URL cambió (el túnel o el servidor se reinició)

**En una línea:** `ssh root@IP /opt/nutrisaas/actualizar-url-tunel.sh`

Lee la URL nueva de los registros del túnel, la guarda en `ORIGEN_PUBLICO`, reinicia el backend con ese origen e imprime la URL (`produccion/demo-vps/actualizar-url-tunel.sh`). Si la URL no cambió, solo la muestra. Para ver la URL actual sin cambiar nada:

```bash
ssh root@IP 'docker logs nutrisaas-tunel 2>&1 | grep -o "https://[a-z0-9-]*.trycloudflare.com" | tail -1'
```

**Si cambió, el APK ya generado deja de conectar y hay que regenerarlo** (sección 6).

## 6. APK de Android (Expo)

- Proyecto de EAS: `@charlitosog/nutrisaas-mobile` (id `8940a8f6-c304-466d-99ef-293b1eb30a5e`). El keystore de firma lo generó y lo guarda Expo.
- Variables del entorno `production` de EAS (públicas, no son secretos): `EXPO_PUBLIC_API_URL` (la URL de la API) y `EAS_PROJECT_ID`. `app.config.js` **aborta** la compilación si la URL no es `https://`.
- El primer build falló en «Install dependencies» porque el `package-lock.json` estaba sincronizado para npm 11 y EAS usa npm 10 (`Missing: react-native-worklets@0.10.5 from lock file`). Se arregló regenerando el lock con npm 10.9.11 (PR [nutrisaas-mobile #20](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/20)); `package.json` no cambió.

### Regenerar el APK con una URL nueva

```bash
cd nutrisaas-mobile && export EAS_PROJECT_ID=8940a8f6-c304-466d-99ef-293b1eb30a5e
npx eas-cli env:create --environment production --name EXPO_PUBLIC_API_URL --value https://URL-NUEVA --visibility plaintext --force --non-interactive
npx eas-cli build --profile production --platform android --non-interactive
```

Primero hay que haber iniciado sesión con `npx eas-cli login` (se escribe a mano). El enlace de descarga del APK sale en la página del build de Expo. **El APK no se pudo instalar ni probar:** nadie del equipo tiene un teléfono Android.

## 7. Cómo apagarlo o quitarlo

```bash
cd /opt/nutrisaas && docker compose --env-file .env.prod -f docker-compose.prod.yml down        # conserva los datos
docker compose --env-file .env.prod -f docker-compose.prod.yml down -v                          # BORRA la base de datos
docker rm -f nutrisaas-tunel                                                                     # cierra la URL pública
```

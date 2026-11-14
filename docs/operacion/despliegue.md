# Despliegue en la nube (HU-32)

Guía para llevar NutriSaaS a un servidor real: **Azure for Students** (máquina virtual Ubuntu), **dominio propio**, **Resend** para el correo y **Backblaze B2** para los respaldos. Los pasos con tu cuenta o tu llave los ejecutas tú; los comandos están listos para copiar.

> Decisiones del equipo (2026-11-14): máquina virtual en Azure for Students; dominio propio (gratis con el GitHub Student Pack o comprado); SMTP con Resend; respaldos en Backblaze B2; sin teléfono Android en el equipo (sin prueba de push en Android).

## 1. Lo que necesitas antes

| Qué | Dónde | Para qué |
|---|---|---|
| Cuenta de Azure for Students | https://azure.microsoft.com/free/students/ (correo escolar; $100 de crédito por 12 meses, sin tarjeta) | La máquina virtual |
| Dominio propio | Student Pack: .me en Namecheap por un año; o cualquier registrador | HTTPS y correo con SPF/DKIM |
| Cuenta de Resend | https://resend.com (gratis: 3,000 correos/mes, máximo 100 al día, 3 dominios) | Correo real |
| Cuenta de Backblaze B2 | Ya creada (bucket `nutrisaas-respaldos`) | Respaldos |
| Par de llaves SSH de despliegue | Se genera abajo | Que GitHub entre al servidor |

**Tamaño de la VM.** El mínimo es 2 vCPU, 2 GB de RAM y 25 GB de disco con Ubuntu 24.04 LTS. La VM gratuita B1s de Azure (1 vCPU, 1 GB) **no** alcanza. Elige una de al menos 2 vCPU y 4 GB (por ejemplo `Standard_B2s`) y mira el costo por hora en el portal antes de crearla: con ese gasto el crédito de $100 dura unos meses, no un año. *(Precio de Azure no verificado hoy: confírmalo en la calculadora de Azure.)* La página de Azure for Students también lista VM burstable gratuitas por 12 meses (B2pts v2, B2ats v2); revisa en el portal si alguna cumple 2 vCPU y 4 GB, porque no gastaría crédito.

## 2. Crear la máquina virtual (tú, en el portal de Azure)

1. **Crear un recurso → Máquina virtual.** Región cercana a tus usuarios (por ejemplo México Central o Este de EE. UU.).
2. **Imagen:** Ubuntu Server 24.04 LTS. **Tamaño:** ver arriba. **Disco:** 30 GB o más.
3. **Autenticación:** llave pública SSH (genera una nueva). Guarda el `.pem` en Bitwarden. Usuario administrador: `azureuser`.
4. **Puertos de entrada:** marca SSH (22), HTTP (80) y HTTPS (443).
5. Crea la VM y anota su **IP pública**. En la VM, **Configuración → Dirección IP** pon la IP como **estática** (si no, cambia al reiniciar y rompe el DNS).

## 3. DNS

En tu registrador crea un registro **A**: `app` (o el nombre que elijas) → la IP de la VM. Comprueba que resuelve (puede tardar unos minutos):

```bash
dig +short app.tudominio.mx     # debe mostrar la IP de la VM
```

Let's Encrypt necesita que ese nombre apunte a la VM antes de arrancar Caddy.

## 4. Llave SSH solo para despliegue

En tu computadora (no en el servidor):

```bash
ssh-keygen -t ed25519 -f ~/nutrisaas-despliegue -C "despliegue-nutrisaas" -N ""
cat ~/nutrisaas-despliegue.pub      # esta es la PÚBLICA; la usa el script
```

La **privada** (`~/nutrisaas-despliegue`) se guarda en Bitwarden y después se pega en el *secret* `SSH_LLAVE_DESPLIEGUE` de GitHub (sección 8). Borra el archivo local cuando esté guardada: `shred -u ~/nutrisaas-despliegue`.

## 5. Preparar el servidor

Copia la carpeta `produccion/` a la VM y ejecuta el script (idempotente):

```bash
# en tu computadora, desde nutrisaas-infra/
scp -i ~/azure.pem -r produccion azureuser@<IP>:~/produccion
ssh -i ~/azure.pem azureuser@<IP>
# ya en la VM:
sudo LLAVE_SSH_PUBLICA="$(cat <<'EOF'
ssh-ed25519 AAAA... despliegue-nutrisaas
EOF
)" bash ~/produccion/preparar-servidor.sh
```

Qué hace `preparar-servidor.sh`: crea el usuario `despliegue` (solo con llave SSH); desactiva el acceso por SSH como root y con contraseña (el archivo `00-nutrisaas.conf` gana sobre los de cloud-init); activa `ufw` (solo 22, 80 y 443) y `fail2ban`; activa las actualizaciones automáticas de seguridad; instala Docker Engine y el plugin Compose desde el repositorio oficial; y crea `/opt/nutrisaas` con `docker-compose.prod.yml`, `Caddyfile` y un `.env.prod` vacío con permisos 600.

**Antes de cerrar la sesión**, abre **otra terminal** y comprueba que entras con la llave de despliegue:

```bash
ssh -i ~/nutrisaas-despliegue despliegue@<IP>
```

Si funciona, ya puedes cerrar la sesión de `azureuser`. Si no, no cierres esa sesión: arréglalo desde ahí.

> El *firewall* del servidor es `ufw`; Azure tiene además su propio grupo de seguridad de red, que ya dejaste con 22, 80 y 443. Docker publica solo 80 y 443 (Caddy); la base de datos no publica ningún puerto.

## 6. Correo con Resend

1. En Resend, **Domains → Add Domain** con tu dominio (o un subdominio, por ejemplo `correo.tudominio.mx`).
2. Resend muestra registros **DNS** (SPF `TXT`, DKIM `CNAME`/`TXT`, a veces MX para rebotes): créalos en tu registrador y pulsa **Verify**. Sin dominio propio no hay SPF ni DKIM, y el correo cae en spam.
3. **API Keys → Create API Key** con permiso de envío. Guárdala en Bitwarden.
4. En `.env.prod`: `SMTP_HOST=smtp.resend.com`, `SMTP_PORT=587`, `SMTP_USER=resend`, `SMTP_PASSWORD=<la API key>`, `MAIL_REMITENTE=NutriSaaS <no-responder@tudominio.mx>`. *(Confirma estos valores en la documentación de SMTP de Resend al configurarlo.)*
5. Límite: 100 correos al día. Alcanza para la demostración; se registra como límite conocido.

## 7. Completar y arrancar

Entra como `despliegue` y edita `/opt/nutrisaas/.env.prod` (cada variable está documentada en `.env.prod.example`). Los secretos se generan en el servidor:

```bash
ssh -i ~/nutrisaas-despliegue despliegue@<IP>
cd /opt/nutrisaas
openssl rand -base64 48      # úsalo para POSTGRES_PASSWORD y otra vez para JWT_SECRET
nano .env.prod
```

Las variables a completar son: `DOMINIO`, `CORREO_ACME`, `BACKEND_TAG`, `WEB_TAG`, `RESPALDO_TAG`, `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `JWT_SECRET`, `SMTP_*`, `MAIL_REMITENTE`, `SOPORTE_CORREO`, `PAGOS_CORREO`, `PAGOS_INSTRUCCIONES`, `NUTRISAAS_ADMIN_*`, `AGE_LLAVE_PUBLICA`, `RESPALDO_DESTINO`, `B2_KEY_ID` y `B2_APPLICATION_KEY`. Las imágenes se publican con la sección 8; hasta entonces no hay nada que descargar.

Arranque y comprobación:

```bash
docker compose --env-file .env.prod -f docker-compose.prod.yml pull
docker compose --env-file .env.prod -f docker-compose.prod.yml up -d
docker compose --env-file .env.prod -f docker-compose.prod.yml ps
curl -s https://app.tudominio.mx/api/actuator/health      # {"status":"UP"}
```

Después de crearse el primer administrador, **borra `NUTRISAAS_ADMIN_PASSWORD` de `.env.prod`**.

## 8. Entrega continua (secrets y workflows)

Se completa en la Fase 2 de 4D. Los *secrets* se definen en GitHub (**Settings → Environments → produccion**) y **nunca** en el repositorio; aquí solo van sus nombres:

| Secret | Contenido |
|---|---|
| `SSH_HOST` | IP o dominio de la VM |
| `SSH_USUARIO` | `despliegue` |
| `SSH_LLAVE_DESPLIEGUE` | Llave **privada** de despliegue (sección 4) |
| `SSH_HOST_CLAVE` | Huella de la VM (salida de `ssh-keyscan -t ed25519 <IP>`) para no confiar a ciegas |

## 9. Costo mensual estimado

| Concepto | Costo |
|---|---|
| VM de Azure | Sale del crédito de $100 de Azure for Students (precio por hora a confirmar en el portal) |
| Dominio | $0 el primer año con el Student Pack (después, el del registrador) |
| Resend | $0 (3,000/mes, 100/día) |
| Backblaze B2 | $0 (10 GB gratis; los respaldos pesan unos MB) |
| GitHub Container Registry | $0 para repositorios públicos; revisa el límite si son privados |

## 10. Limitaciones conocidas

- Sin teléfono Android en el equipo: no se prueba el push real en Android ni se verifica la instalación del APK en un dispositivo.
- iPhone: solo con Expo Go (TestFlight y el push en iOS requieren Apple Developer, fuera del alcance).
- Una sola máquina: no hay alta disponibilidad. Un reinicio del servidor deja la app fuera unos minutos; los contenedores usan `restart: unless-stopped`.
- Los respaldos son diarios (RPO de hasta 24 h), ver `respaldos.md`.

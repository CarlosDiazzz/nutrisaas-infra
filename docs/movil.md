# Probar la app móvil en un teléfono (Expo Go)

La app del paciente (`nutrisaas-mobile`) se prueba en un teléfono real con **Expo Go** mientras se desarrolla. Las notificaciones push **no** funcionan en Expo Go para Android: se prueban con una *development build* (sección 3E del Sprint 3).

## Requisitos

- Node 24 y `npm install` hecho en `nutrisaas-mobile`.
- El stack local en marcha, desde `nutrisaas-infra`:
  ```bash
  docker compose -f docker-compose.yml -f docker-compose.local.yml up -d
  ```
  El override local publica el backend en `0.0.0.0` para que el teléfono lo alcance. La base de datos sigue solo en `127.0.0.1`.
- El teléfono y la computadora en la **misma red Wi-Fi**.
- Expo Go instalado en el teléfono. El SDK de la app (57) debe ser compatible con la versión de Expo Go: si Expo Go te pide otra versión, consulta https://expo.dev/changelog para ver qué SDK soporta hoy.

## 1. Averiguar la IP de la computadora

```bash
hostname -I          # Linux: usa la de tu red Wi-Fi, por ejemplo 192.168.1.50
ipconfig getifaddr en0   # macOS
```

## 2. Apuntar la app al backend

En `nutrisaas-mobile`, copia `.env.example` a `.env` y pon la IP y el puerto del backend (`BACKEND_PORT` de tu `.env` de infra, por defecto 8080):

```bash
EXPO_PUBLIC_API_URL=http://192.168.1.50:8082
```

`localhost` no sirve: en el teléfono sería el propio teléfono. Comprueba desde el navegador del teléfono que `http://192.168.1.50:8082/actuator/health` responde `{"status":"UP"}`.

## 3. Arrancar Expo

```bash
cd nutrisaas-mobile
npx expo start
```

Escanea el código QR con la cámara (iOS) o desde Expo Go (Android). Si cambias el `.env`, reinicia con `npx expo start -c`.

## Cuentas de prueba

- Un paciente de prueba se crea desde la web: **Expediente → Consultas y mediciones → Aplicación móvil → Invitar a la app**. El correo llega a Mailpit (http://localhost:8025) con el código `XXXX-XXXX`.
- En la app: **Activar mi cuenta con un código**, con ese correo y el código (acepta minúsculas y sin guion).

## Si no conecta

| Síntoma | Causa probable |
|---|---|
| «No pudimos conectar con el servidor» | Otra red Wi-Fi, IP equivocada o **firewall** bloqueando el puerto del backend. |
| El navegador del teléfono tampoco abre `/actuator/health` | Firewall. En Linux con ufw: `sudo ufw allow 8082/tcp` (solo mientras pruebas) o `sudo ufw allow from 192.168.1.0/24 to any port 8082 proto tcp`. En macOS y Windows, permite la conexión entrante cuando el sistema lo pregunte. |
| Funciona en el emulador pero no en el teléfono | El emulador de Android usa `http://10.0.2.2:<puerto>` para llegar a la computadora. |
| La IP cambió | Vuelve a ejecutar el paso 1 y reinicia Expo con `-c`. |
| «Network request failed» solo en Android con una build de desarrollo | Android bloquea HTTP sin cifrar en las builds; en Expo Go no ocurre. La *development build* lo habilita solo en su perfil de desarrollo (sección 3E). |

El tráfico entre el teléfono y el backend local va **sin cifrar**: usa solo datos de prueba y una red de confianza.

---

# Notificaciones push (HU-28)

La app avisa al paciente de su cita, de un plan nuevo y de que registre su peso. El backend guarda siempre el aviso en la bandeja y, después de confirmar la operación, lo envía a Expo; si el push falla, el aviso sigue en la bandeja.

## Qué se puede probar y dónde

| Parte | Expo Go | Development build |
|---|---|---|
| Todo lo demás (login, plan, progreso, bandeja de avisos) | Sí | Sí |
| Registrar el teléfono y **recibir** push en **Android** | **No** (Expo Go lo quitó en el SDK 53) | Sí |
| Registrar el teléfono y recibir push en **iPhone** | Depende de Expo Go; el proyecto no lo da por probado | Requiere una cuenta de **Apple Developer** (de pago); queda fuera del Sprint 3 |

La bandeja de avisos funciona siempre: en Expo Go de Android el interruptor «Notificaciones» del Perfil aparece deshabilitado y lo explica.

## 1. Cuenta y proyecto de Expo (una vez)

1. Crea tu cuenta en https://expo.dev e inicia sesión: `npx eas-cli login`.
2. Desde `nutrisaas-mobile`: `npx eas-cli init`. Crea el proyecto en **tu** cuenta y devuelve su `projectId`.
3. `app.config.js` lo lee de la variable `EAS_PROJECT_ID`:
   - para desarrollo local, agrégala a `nutrisaas-mobile/.env`;
   - para compilar en la nube, agrégala al perfil en `eas.json` (`"env": { "EAS_PROJECT_ID": "…" }`) o con `npx eas-cli env:create`.

## 2. Credenciales de Android (FCM V1)

Expo envía el push a Android a través de Firebase Cloud Messaging. Hacen falta dos archivos de **tu** proyecto de Firebase:

1. En https://console.firebase.google.com crea un proyecto (o usa uno existente).
2. Agrega una **app de Android** con el nombre de paquete `mx.nutrisaas.paciente` (el de `app.config.js`; todas las variantes lo comparten).
3. Descarga **`google-services.json`** y déjalo en la raíz de `nutrisaas-mobile` (está en `.gitignore`; no lo subas).
4. En Firebase: *Configuración del proyecto → Cuentas de servicio → Generar nueva clave privada*. Ese JSON es la **cuenta de servicio de FCM V1**.
5. Súbelo a EAS: `npx eas-cli credentials` → *Android* → perfil `development` → *Google Service Account* → *Manage your Google Service Account Key for Push Notifications (FCM V1)* → *Set up a Google Service Account Key for Push Notifications* y elige el archivo.
6. Para compilar en la nube sin dejar `google-services.json` en tu disco, súbelo como archivo de EAS: `npx eas-cli env:create --name GOOGLE_SERVICES_JSON --type file --value ./google-services.json --visibility secret`.

## 3. Crear la development build de Android

```bash
cd nutrisaas-mobile
npx eas-cli build --profile development --platform android
```

- El perfil `development` (en `eas.json`) incluye `expo-dev-client` y habilita **HTTP sin cifrar solo en esa variante**, para llegar al backend local con `http://<IP>:8082`. Los perfiles `preview` y `production` exigen HTTPS.
- Al terminar, EAS da un enlace/QR para instalar el `.apk` en el teléfono (permite instalar apps de origen desconocido).
- Alternativa sin la nube, con el teléfono conectado por USB y Android Studio instalado: `APP_VARIANT=development npx expo run:android`.

## 4. Probar el push de punta a punta

1. Levanta el stack local y apunta la app a tu IP (secciones anteriores). Arranca Metro con `npx expo start --dev-client` y abre la development build.
2. Inicia sesión como paciente. Tras el **primer** inicio de sesión la app pide el permiso de notificaciones y registra el teléfono (Perfil → «Notificaciones» queda encendido).
3. Desde la web, **activa un plan** de ese paciente: llega «Tienes un plan nuevo» y, al tocarlo, se abre Mi plan (también si la app estaba cerrada).
4. Para el recordatorio de cita: agenda una cita en las próximas 24 horas; el recordatorio horario la envía («Tu cita es mañana»). Con `RECORDATORIOS_CRON="*/15 * * * * *"` en `.env` se adelanta.
5. Recordatorio de peso: se envía los lunes a las 9:00 (hora del consultorio) a quien tiene plan vigente y no registró peso en 7 días. Para probarlo hoy: pon `PROGRESO_SEMANAL_CRON="*/15 * * * * *"` y ajusta `nutrisaas.progreso-semanal.dia-de-la-semana` y `hora` con las variables de entorno de Spring (`NUTRISAAS_PROGRESO_SEMANAL_DIA_DE_LA_SEMANA`, `NUTRISAAS_PROGRESO_SEMANAL_HORA`, que hay que pasar al contenedor del backend).

Para comprobar un token sin pasar por el backend: copia el `ExponentPushToken[…]` (se imprime al registrar en la bandeja de Expo) y envíalo desde https://expo.dev/notifications.

## Si no llega

| Síntoma | Causa probable |
|---|---|
| El interruptor del Perfil está deshabilitado | Expo Go de Android o un emulador sin Google Play; usa la development build en un teléfono real. |
| «Falta configurar el proyecto de notificaciones» | No hay `EAS_PROJECT_ID` (paso 1). |
| El token se registra pero no llega nada en Android | Falta la clave de la cuenta de servicio de FCM V1 en EAS, o el `google-services.json` es de otro paquete. |
| Llega con la app cerrada pero no con la app abierta | El manejador de primer plano ya muestra banner y lista; reinstala la build si venías de una versión anterior. |
| En el log del backend: `Expo rechazó el push … (InvalidCredentials)` o `MismatchSenderId` | Credenciales de FCM incorrectas (paso 2). |
| En el log: `DeviceNotRegistered` | El teléfono desinstaló la app: el backend ya borró ese dispositivo. |

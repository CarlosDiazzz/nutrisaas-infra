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

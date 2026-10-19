# Sprint 3 — Aplicación móvil del paciente

## Objetivo

Que el paciente use NutriSaaS desde su teléfono: que su nutriólogo lo invite desde la web, que active su cuenta con un código, vea su inicio y su plan, registre su peso, consulte su progreso en una gráfica y reciba avisos. Alcance: backend, web, móvil e infra (es el primer Sprint con la app `nutrisaas-mobile`).

## Historias (32 puntos)

| HU | Historia | Puntos | Sección |
|---|---|---|---|
| HU-23 | Invitar paciente a la aplicación móvil | 3 | 3A |
| HU-24 | Inicio de sesión y pantalla principal en la aplicación móvil | 8 | 3B |
| HU-25 | Consultar plan nutricional asignado en la aplicación móvil | 5 | 3C |
| HU-26 | Registrar peso y medidas desde la aplicación móvil | 3 | 3D |
| HU-27 | Visualizar gráficas de progreso en la aplicación móvil | 5 | 3D |
| HU-28 | Notificaciones push al paciente | 8 | 3E |
| | **Total** | **32** | |

> **Alcance de «terminada».** Las seis historias están programadas, probadas de forma automática y fusionadas. La **entrega real de un push en un teléfono no se pudo probar** (ver «Deuda técnica» en el resumen final y `docs/movil.md`): no hay teléfono Android ni emulador, y en iPhone hace falta una cuenta de Apple Developer de pago. Lo demás de HU-28 (bandeja, registro del dispositivo, formato de la API de Expo, envío después del commit) sí está probado.

## Pendientes técnicos de la retrospectiva del Sprint 2 (Fase 0 de la sección 3A)

| Tema | Resultado | PR |
|---|---|---|
| Aislamiento de `menu_alimentos` (disparador, migración `V2_3`) | Un menú no puede usar un alimento de otro consultorio; lo rechaza la base de datos | backend [#11](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/11), infra [#2](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/2) |
| Caché de Maven en Docker | `Dockerfile` de varias etapas con caché de BuildKit; `cache: maven` en el CI | backend [#12](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/12) |
| Plantilla de pull request | `.github/pull_request_template.md` con historia, cambios, pruebas y capturas | backend [#13](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/13), web [#15](https://github.com/CarlosDiazzz/nutrisaas-web/pull/15), infra [#1](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/1), móvil [#9](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/9) |

Con esto se cumple el acuerdo de la retrospectiva del Sprint 2: **cada historia entró a `develop` por pull request** (en el Sprint 2 no se abrieron).

## Pull requests fusionados a `develop`

| HU | Backend | Web | Móvil | Infra |
|---|---|---|---|---|
| HU-23 | [#14](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/14) | [#16](https://github.com/CarlosDiazzz/nutrisaas-web/pull/16) | — | [#3](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/3) |
| HU-24 | [#15](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/15) | — | [#10](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/10) | [#4](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/4) |
| HU-25 | [#16](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/16) | — | [#11](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/11) | — |
| HU-26 | [#17](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/17) | — | [#12](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/12) y [#13](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/13) (ver nota) | [#5](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/5) |
| HU-27 | [#18](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/18) | [#17](https://github.com/CarlosDiazzz/nutrisaas-web/pull/17) | (el mismo de HU-26) | (el mismo de HU-26) |
| HU-28 | [#19](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/19) | — | [#14](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/14) | [#6](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/6) |
| Cierre | — | [#18](https://github.com/CarlosDiazzz/nutrisaas-web/pull/18) (recorrido E2E) | [#15](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/15) (prueba inestable) | `docs/sprint-3` (este PR) |

> **Nota (móvil #12 y #13).** El PR #12 se fusionó sobre la rama de HU-25 porque no se pudo cambiar su base a `develop`; el #13 llevó ese contenido a `develop`. El resultado en `develop` es el correcto, pero el historial tiene ese rodeo.

Versión del Sprint: **v0.3.0** en los cuatro repositorios (se etiqueta al fusionar `develop` en `main`; ver `CHANGELOG.md` de cada uno) `[COMPLETAR: enlace al APK de preview, si se genera]`.

## Cómo probar

1. **Levantar todo** (desde `nutrisaas-infra`, con un `.env` basado en `.env.example`):

   ```bash
   docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --build
   ```

   Web en `http://localhost:5173`, API en `http://localhost:8082`, correo de prueba (Mailpit) en `http://localhost:8025`.
2. **Datos de demostración** para la app: `scripts/sembrar-demo-movil.sh` (plan, menú y cita de Ana), `scripts/sembrar-progreso-demo.sh` (la serie de peso de Ana) y `scripts/sembrar-avisos-demo.sh` (tres avisos en la bandeja).
3. **Invitar a Ana desde la web:** entrar con `demo@nutrisalud.mx` / `Demo-nutrisaas-2027` → Pacientes → Ana → pestaña *Consultas y mediciones* → tarjeta «Aplicación móvil» → «Invitar a la app». El código `XXXX-XXXX` llega a Mailpit.
4. **Instalar la app en el teléfono** (guía completa en [`docs/movil.md`](../movil.md)):
   1. Instalar **Expo Go** (App Store o Google Play).
   2. En `nutrisaas-mobile`, copiar `.env.example` a `.env` y poner `EXPO_PUBLIC_API_URL=http://<IP de tu computadora>:8082` (teléfono y computadora en la misma red Wi-Fi; si la red cambia, la IP cambia y hay que actualizarla).
   3. `npm install && npx expo start -c` y escanear el QR con la cámara (iPhone) o con Expo Go (Android).
   4. Activar la cuenta de Ana con el código del paso 3 (en la demo se usó `ana.lopez@correo.mx` con la contraseña `Ana-nutrisaas-2027`, la que esperan `sembrar-progreso-demo.sh` y `sembrar-avisos-demo.sh`) y entrar con ella.
5. **Pruebas automáticas:**

   ```bash
   cd nutrisaas-backend && ./mvnw clean verify                         # 541 pruebas + regla de cobertura de JaCoCo
   cd nutrisaas-web && npm run lint && npm test && npm run build      # 287 pruebas
   cd nutrisaas-mobile && npm run lint && npx tsc --noEmit && npm test # 183 pruebas
   cd nutrisaas-web && node scripts/flujo-sprint3-e2e.mjs             # recorrido completo (stack en marcha)
   ```

   Otros recorridos del Sprint: `scripts/invitar-e2e.mjs` (invitación, reenvío, revocación y activación) y `scripts/captura-progreso.mjs`.

## Contenido de esta carpeta

| Archivo | Qué es |
|---|---|
| [`codificacion.md`](codificacion.md) | Clases y componentes principales por HU y cinco fragmentos con su principio SOLID o patrón |
| [`pruebas_aceptacion.md`](pruebas_aceptacion.md) | PA-23 a PA-28 con escenario, datos, esperado, obtenido, estado y evidencia |
| [`pruebas_automatizadas.md`](pruebas_automatizadas.md) | Conteo por tipo y repo, cobertura y valores de Ana (esperado contra obtenido) |
| [`retrospectiva.md`](retrospectiva.md) | Puntos, velocidad de los tres Sprints, qué salió bien, qué mejorar y acuerdos |
| [`diagramas/`](diagramas/) | Clases de `invitaciones` y `notificaciones`, secuencias de «Activar cuenta» y «Push al activar un plan» y navegación de la app, en Mermaid y PNG |
| [`capturas/`](capturas/) | Capturas reales del Sprint |
| [`comparaciones/`](comparaciones/) | Diseño y pantalla real lado a lado |

## Capturas

| Pantalla | Archivo | Estado |
|---|---|---|
| Móvil · Inicio de sesión | `capturas/movil_login.png` | Disponible |
| Móvil · Activar cuenta | `capturas/movil_activar.png` | Disponible |
| Correo de invitación (Mailpit) | `capturas/correo_invitacion_mailpit.png` | Disponible |
| Web · Tarjeta «Aplicación móvil» (sin cuenta, pendiente y activa) | `capturas/web_app_movil_*.png` | Disponible |
| Web · Invitar (modal) | `capturas/web_invitar_modal.png` | Disponible |
| Web · Pestaña Progreso | `capturas/web_progreso.png`, `capturas/web_progreso_e2e.png` | Disponible |
| Móvil · Inicio, Mi plan, Progreso, Registrar, Avisos y Perfil | `capturas/movil_*.png` | **Pendiente**: se toman del teléfono `[COMPLETAR]` |
| Push recibido en Android | `capturas/push_android.png` | **No disponible**: no hubo prueba real |

## Diferencias de diseño pendientes

La comparación lado a lado de las pantallas móviles está pendiente de las capturas del teléfono; se completa en `comparaciones/` cuando existan. Diferencias ya conocidas:

1. Hermes (el motor de JavaScript de la app) no trae nombres de meses y días en español: la app los pone con tablas propias (`fechas.ts`); el resultado coincide con el diseño.
2. Los iconos son los de `lucide-react-native`; las imágenes de diseño usan glifos de texto.
3. El estado «hoy» de la gráfica y las fechas dependen de la zona horaria del consultorio, no de la del teléfono (una cita a las 10:00 de Oaxaca se ve a las 10:00 aunque el teléfono esté en otra zona).

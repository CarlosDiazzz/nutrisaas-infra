# Sprint 4 — Administración, suscripciones, producción y cierre

## Objetivo

Que NutriSaaS funcione como un servicio real: un administrador de la plataforma da de alta, cobra y suspende consultorios **sin ver datos clínicos**; cada consultorio tiene una suscripción con límites y un **modo de solo lectura** al vencer; el sistema está listo para correr en la nube con HTTPS y **respaldos automáticos cifrados**; la app se puede instalar desde un APK; y todo queda probado y documentado. Es el **último Sprint** y termina con la versión `v1.0.0`.

## Historias (32 puntos)

| HU | Historia | Puntos | Sección | Estado |
|---|---|---|---|---|
| HU-30 | Gestión de suscripción del nutriólogo | 8 | 4A | **Terminada** |
| HU-29 | Panel del administrador | 5 | 4B | **Terminada** |
| HU-33 | Respaldo automático de la base de datos | 3 | 4C | **Terminada con límites** |
| HU-32 | Despliegue en la nube y distribución de la app móvil | 8 | 4D | **Parcial** (sin despliegue real ni APK) |
| HU-31 | Pruebas de integración y usabilidad con la clínica piloto | 5 | 4E | **Parcial** (sin sesiones de usabilidad) |
| HU-34 | Documentación técnica y manual de usuario | 3 | 4F | **Parcial** (esta carpeta; faltan los manuales) |
| | **Total** | **32** | | **16 terminados y 16 parciales** |

> **Alcance de «terminada».** El equipo decidió **no desplegar en la nube** en este Sprint (sin compras ni cuentas nuevas): «producción» se ensayó en local con el mismo `docker-compose.prod.yml`. No hay **URL de producción** ni **APK**, el push en Android y en iOS no se probó, y las sesiones de usabilidad con participantes las conduce el equipo. Cada una de estas limitaciones está registrada con su estado en [`pruebas_aceptacion.md`](pruebas_aceptacion.md) y en [`retrospectiva.md`](retrospectiva.md); aquí no se presentan como logradas.

## Pendiente a cargo del equipo (no se hizo porque lo desarrollan o deciden otras personas)

Todo lo que depende solo del código quedó hecho, probado y fusionado. Lo siguiente **no se hizo a propósito**: necesita a otras personas, cuentas o dispositivos que el código no puede reemplazar. Cada punto indica qué se necesita y dónde está lo ya preparado.

| # | Qué falta | Quién | Qué se necesita | Ya está listo |
|---|---|---|---|---|
| 1 | **Sesiones de usabilidad** (HU-31): ≥ 3 personas en el rol de nutrióloga y ≥ 3 de paciente, el cálculo del SUS, la lista de problemas y la corrección de los de severidad 3 y 4 | El equipo conduce las sesiones; después se analizan | Participantes (de preferencia con relación con la nutrición), una hora cada uno, impresión de los materiales y pasar las hojas sin nombres reales (P1, P2…) | Protocolo, guion, consentimiento, tarjetas, SUS, hoja de registro, `usabilidad/levantar.sh`, `preparar-sesion.mjs`, `sus.mjs`, `analizar.mjs` (13 pruebas) y [`usabilidad/resultados.md`](usabilidad/resultados.md) con su estructura |
| 2 | **Capturas del iPhone** de la app (Sprint 3 y 4) y sus comparaciones con el diseño | Quien tiene el iPhone | Expo Go y la IP de la computadora en `EXPO_PUBLIC_API_URL` (`docs/movil.md`); tomar Inicio, Mi plan, Progreso, Registrar, Avisos y Perfil | Datos de Ana (`scripts/sembrar-*.sh`) y la lista de pantallas en `docs/sprint-3/README.md` |
| 3 | **Despliegue real en la nube** de `v1.0.0` (HU-32) con URL, HTTPS, correo real y las capturas del candado, securityheaders.com y SSL Labs | El equipo (cuentas y pagos propios) | Máquina virtual (se eligió Azure for Students), dominio propio y su DNS, Resend con SPF y DKIM, *secrets* de GitHub y el *environment* `produccion` con revisores | `docs/operacion/despliegue.md`, `produccion/preparar-servidor.sh`, `desplegar.sh`, el workflow `desplegar` y las imágenes por etiqueta `v*` |
| 4 | **APK de Android** (generarlo, instalarlo y enlazarlo) | Quien tenga la cuenta de Expo | `eas login`, `eas init`, la variable de EAS `EXPO_PUBLIC_API_URL` con la URL `https://` de producción y `eas build --profile production`; un teléfono Android para instalarlo | `eas.json` y `app.config.js` (abortan si la URL no es `https://`) y `nutrisaas-mobile/README.md` |
| 5 | **Push real** en Android (Firebase y un teléfono) y decisión sobre iOS (Apple Developer, de pago) | El equipo | Proyecto de Firebase, `google-services.json`, cuenta de servicio FCM V1 en EAS y una *development build* | Guía en `docs/movil.md`; el envío está probado con WireMock |
| 6 | **Aceptación del Product Owner**: firma de las pruebas de aceptación y decidir si las historias parciales (HU-32, HU-31 y HU-34) cuentan como terminadas | Product Owner | Revisar [`pruebas_aceptacion.md`](pruebas_aceptacion.md) y la velocidad de [`retrospectiva.md`](retrospectiva.md) | Estados honestos por historia y las dos lecturas de la velocidad (34.25 o 38.25) |
| 7 | **Partes de la retrospectiva que solo conoce el equipo**: fechas de las ceremonias, periodo del Sprint, roles, opiniones y responsables de los acuerdos | El equipo | Completar todos los `[COMPLETAR]` de `retrospectiva.md`, `pruebas_aceptacion.md` y de este README | Estructura, datos y propuestas ya escritos |
| 8 | **Decisiones y recursos del equipo**: el *secret* `REPOS_TOKEN` para correr el E2E en GitHub, si las pruebas de la web entran al CI, qué catálogo de alimentos se carga en producción (derechos del SMAE) y una clave de NVD para OWASP dependency-check | El equipo | Crear el token, decidir y, en su caso, solicitar la clave | `.github/workflows/e2e.yml` (avisa y no corre mientras falte el token) y las notas de la retrospectiva |
| 9 | **Primera restauración mensual desde Backblaze B2 con la llave privada real**, y que la llave privada esté en la cuenta compartida de al menos dos personas | Quien guarda la llave | La llave privada de `age` del gestor de contraseñas | `docs/operacion/respaldos.md`, sección 4.1 (el respaldo a B2 ya se probó con la llave pública) |

**Otras fases de la sección 4F que no se pidieron en esta entrega:** la verificación integral (fase 1), los tres manuales de usuario (fase 2), la documentación técnica general (arquitectura, runbook, variables de entorno, `api.md` y diccionario de datos; fase 3) y la versión `v1.0.0` con la fusión a `main` y el *release* (fase 5). Hasta que se hagan, PA-34 queda parcial.

## Cierre del Sprint 3 (Fase 0 de la sección 4A)

| Tema | Resultado | PR |
|---|---|---|
| CI del backend en rojo | El cliente HTTP externo negociaba HTTP/2; se fuerza HTTP/1.1 y la regla de CI queda en verde | backend [#25](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/25) |
| Regla «nunca se fusiona un PR con el CI en rojo» en `CLAUDE.md` | En los cuatro repos | web [#21](https://github.com/CarlosDiazzz/nutrisaas-web/pull/21), móvil [#18](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/18), infra [#10](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/10) (en el backend va dentro de #25) |
| Sprint 3 a `main` y etiqueta `v0.3.0` | `develop` fusionado en `main` en los cuatro repos | backend [#21](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/21), web [#20](https://github.com/CarlosDiazzz/nutrisaas-web/pull/20), móvil [#17](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/17), infra [#9](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/9) |
| Deuda: unificar `PacienteActual` y `obtenerActivo` | Sin cambiar el comportamiento | backend [#26](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/26) |
| Deuda: cobertura de la web | `@vitest/coverage-v8`; primera medición 79.1 % de sentencias | web [#22](https://github.com/CarlosDiazzz/nutrisaas-web/pull/22) |
| Capturas del móvil pendientes | **Siguen pendientes**: las toma el equipo con el iPhone (ver «Capturas») | — |

## Pull requests fusionados a `develop`

| HU | Backend | Web | Móvil | Infra |
|---|---|---|---|---|
| HU-30 | [#27](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/27) | [#23](https://github.com/CarlosDiazzz/nutrisaas-web/pull/23) | — | [#11](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/11) (V4, modelo y datos de demostración) |
| HU-29 | [#28](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/28) | [#24](https://github.com/CarlosDiazzz/nutrisaas-web/pull/24) | — | [#12](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/12) |
| Producción (4C, fase 1) | [#29](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/29) | [#25](https://github.com/CarlosDiazzz/nutrisaas-web/pull/25) | — | [#13](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/13) |
| HU-33 | — | — | — | [#14](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/14) |
| HU-32 | [#30](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/30) | [#26](https://github.com/CarlosDiazzz/nutrisaas-web/pull/26) | [#19](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/19) | [#15](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/15) |
| HU-31 (pruebas) | — | — | — | [#16](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/16) (E2E y prueba de humo), [#17](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/17) (k6, ZAP y axe) |
| HU-31 (defectos) | [#31](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/31) (pruebas y fecha real), [#32](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/32) (deadlock del login) | [#27](https://github.com/CarlosDiazzz/nutrisaas-web/pull/27) (foco de los modales), [#28](https://github.com/CarlosDiazzz/nutrisaas-web/pull/28) (contraste) | — | — |
| HU-31 (usabilidad) | — | — | — | [#18](https://github.com/CarlosDiazzz/nutrisaas-infra/pull/18) (materiales y herramientas; `[COMPLETAR: estado]`) |
| HU-34 | — | — | — | `docs/sprint-4` (este PR) |

**URL de producción:** no existe (no se desplegó). **APK:** no se generó. `[COMPLETAR: URL y enlace del APK cuando existan]`.

**Versión del Sprint:** `v1.0.0` **aún no se etiqueta** (se etiqueta al fusionar `develop` en `main`, en la sección 4F, fase 5). La versión actual en `main` es `v0.3.0`.

## Cómo probar

1. **Levantar el stack de desarrollo** (desde `nutrisaas-infra`, con un `.env` basado en `.env.example`):

   ```bash
   docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --build
   ```

   Web en `http://localhost:5173`, API en `http://localhost:8082` y correo de prueba (Mailpit) en `http://localhost:8025`.
2. **Datos de demostración** (los seis consultorios de la tabla del contexto): `scripts/demo-sprint4.sh` (la cuenta de NutriSalud es `demo@nutrisalud.mx` / `Demo-nutrisaas-2027`; el administrador se crea con `NUTRISAAS_ADMIN_EMAIL` y `NUTRISAAS_ADMIN_PASSWORD` en el `.env`). Para la app: `scripts/sembrar-demo-movil.sh`, `sembrar-progreso-demo.sh` y `sembrar-avisos-demo.sh`.
3. **Ensayo de producción en local** (Caddy con HTTPS, perfil `prod`, PostgreSQL en red interna y respaldos): ver [`produccion/README.md`](../../produccion/README.md) y [`../operacion/despliegue.md`](../operacion/despliegue.md).
4. **Pruebas automáticas:**

   ```bash
   cd nutrisaas-backend && ./mvnw clean verify                          # 696 pruebas + regla de cobertura de JaCoCo
   cd nutrisaas-web && npm run lint && npm test && npm run build       # 487 pruebas
   cd nutrisaas-mobile && npm run lint && npx tsc --noEmit && npm test # 187 pruebas
   cd nutrisaas-infra && e2e/levantar.sh && cd e2e && npm ci && npx playwright test   # 12 pasos E2E + 9 de accesibilidad
   ```

5. **Carga, seguridad y usabilidad:** `carga/ejecutar.sh` (k6), `seguridad/zap.sh` (OWASP ZAP) y `usabilidad/levantar.sh` con `usabilidad/preparar-sesion.mjs` (ver los README de cada carpeta).
6. **Respaldos:** `docs/operacion/respaldos.md` (respaldar, restaurar y el simulacro).

## Contenido de esta carpeta

| Archivo | Qué es |
|---|---|
| [`codificacion.md`](codificacion.md) | Clases y componentes principales por HU y seis fragmentos copiados del código real, con su principio SOLID o patrón |
| [`pruebas_aceptacion.md`](pruebas_aceptacion.md) | PA-29 a PA-34 con escenario, datos, esperado, obtenido, estado y evidencia (con lo **no verificado** a la vista) |
| [`pruebas_automatizadas.md`](pruebas_automatizadas.md) | Conteo por tipo y repo, cobertura, E2E, carga, ZAP, axe y los valores de prueba del contexto (esperado contra obtenido) |
| [`pruebas/`](pruebas/) | Resultados de carga (k6), seguridad (ZAP) y accesibilidad (axe) con su clasificación |
| [`usabilidad/`](usabilidad/) | Protocolo, instrumentos y resultados (pendientes) de las pruebas de usabilidad |
| [`retrospectiva.md`](retrospectiva.md) | Puntos y velocidad de los cuatro Sprints, qué salió bien, qué mejorar, lecciones del proyecto y trabajo futuro |
| [`diagramas/`](diagramas/) | Clases de `suscripciones` y `admin`, secuencias de «Registrar pago» y de «Escritura con suscripción vencida», despliegue y actividad del respaldo y la restauración, en Mermaid y PNG |
| [`capturas/`](capturas/) | Capturas reales del Sprint |
| [`comparaciones/`](comparaciones/) | Diseño y pantalla real lado a lado |

## Capturas

| Pantalla | Archivo | Estado |
|---|---|---|
| Web · Panel del administrador | `capturas/admin_panel.png` | Disponible |
| Web · Lista de consultorios | `capturas/admin_consultorios.png` | Disponible |
| Web · Detalle de consultorio con el modal «Registrar pago» | `capturas/admin_consultorio_detalle.png` | Disponible |
| Web · Planes y bitácora del administrador | `capturas/admin_planes.png`, `capturas/admin_bitacora.png` | Disponible |
| Web · Mi suscripción | `capturas/web_mi_suscripcion.png`, `capturas/web_solicitud_enviada.png` | Disponible |
| Web · Suscripción vencida y modo de solo lectura | `capturas/web_suscripcion_vencida.png`, `capturas/web_solo_lectura.png`, `capturas/web_solo_lectura_pacientes.png` | Disponible |
| Simulacro de restauración (respaldo, verificación y llave equivocada) | `capturas/simulacro_restauracion.png` | Disponible (captura de la terminal, 15/11/2026) |
| Comparaciones con el diseño (panel, consultorios, detalle, Mi suscripción y solo lectura) | `comparaciones/*.png` | Disponible |
| Producción: el navegador con el candado y la calificación de los encabezados (securityheaders.com y SSL Labs) | — | **No disponible**: no se desplegó |
| APK instalado en un teléfono | — | **No disponible**: no se generó el APK |
| Móvil · Inicio, Mi plan, Progreso, Registrar, Avisos y Perfil (pendientes del Sprint 3) | `docs/sprint-3/capturas/movil_*.png` | **Pendiente**: las toma el equipo con el iPhone `[COMPLETAR]` |
| Push recibido en Android o iOS | — | **No disponible**: no hubo prueba real |

## Diferencias de diseño pendientes

Las cinco comparaciones lado a lado del administrador y de la suscripción están en `comparaciones/`. Las diferencias que el equipo detecte al revisarlas se anotan aquí `[COMPLETAR]`. La comparación de las pantallas móviles sigue pendiente de las capturas del teléfono.

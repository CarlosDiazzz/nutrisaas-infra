# HU-31 · Fase 2: rendimiento, seguridad y accesibilidad

Todo se corrió en **local**, sobre el stack de producción de `docker-compose.prod.yml` (Caddy con HTTPS, backend `prod`,
PostgreSQL, respaldos) levantado con `e2e/levantar.sh`, con datos de demostración. **Nada contra producción real** (aún no
existe). Fecha: 2026-11-15.

## 1. Carga con k6 (`carga/`)

**Escenario** (`carga/escenario.js`): 50 usuarios virtuales, rampa de 30 s y **5 min a 50 VU**.

| Perfil | VU | Acciones por sesión |
|---|---|---|
| Nutriólogo | 30 (6 cuentas, 5 sesiones por cuenta) | login → 5 × (lista de pacientes → datos, expediente y consultas de un paciente) con tiempos de lectura de 1–5 s |
| Paciente (app) | 20 (24 cuentas) | login móvil → 5 × (plan vigente + inicio → registro de peso) |

Datos: 6 consultorios, 120 pacientes, 24 cuentas móviles con plan activo (`carga/preparar.mjs`).

**Resultado final** (`carga/reportes/2026-11-15_123357/`): **todos los umbrales pasan**.

| Métrica | Resultado | Umbral |
|---|---|---|
| Peticiones | 11 220 (≈ 31 por segundo) | — |
| Errores HTTP / de negocio | **0.00 %** (0 de 11 220) | < 1 % |
| p95 global | **30.6 ms** | < 500 ms |
| p95 lista de pacientes | 10.3 ms | < 500 ms |
| p95 expediente | 10.6 ms | < 500 ms |
| p95 plan vigente (móvil) | 17.6 ms | < 500 ms |
| p95 registro de peso | 15.6 ms | < 500 ms |
| p95 login | **119 ms** (máx. 176 ms) | < 500 ms |

**Máquina** (`maquina.txt`): Intel Core Ultra 7 258V, 8 hilos, 30 GB de RAM, Ubuntu 26.04, Docker 29.1.3, k6 2.4.0 en
Docker. k6, el stack y el navegador comparten **la misma máquina**: en un servidor real el generador de carga iría aparte.
Backend limitado a 768 MB: terminó con 421–678 MB y menos de 1 % de CPU.

### Defectos que encontró la carga (y se corrigieron)

| # | Síntoma | Causa | Arreglo |
|---|---|---|---|
| 1 | Primera corrida (`2026-11-15_112144`): login con **30 s de espera** y 500/409 en el 78 % de los inicios de sesión, mientras el resto respondía en milisegundos | **Deadlock en `usuarios`** (dos `UPDATE` de la misma fila) y **pool de 10 conexiones agotado** (la bitácora usa `REQUIRES_NEW`: una petición necesita 2 conexiones) | backend [#32](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/32): bloqueo `FOR NO KEY UPDATE` al inicio del login, pool de 30 y espera máxima de 10 s; prueba `LoginConcurrenteIntegrationTest` (12 logins simultáneos) |
| 2 | Con el arreglo y 30 VU **de la misma cuenta** iniciando sesión en el mismo segundo (`2026-11-15_122641`): login p95 10.4 s y 25 errores (0.24 %) | Los inicios de la misma cuenta se hacen cola en la fila y cada uno mantiene una conexión del pool mientras espera; el que tiene el turno necesita una segunda para la bitácora | **No se corrigió el código**: el escenario no era realista (30 nutriólogos reales no comparten cuenta ni llegan en el mismo milisegundo). Se hizo fiel (6 cuentas, rampa de 30 s) y pasó. **Riesgo conocido:** una ráfaga de más de ~15 sesiones simultáneas de una misma cuenta puede agotar el pool; la mitigación estructural sería un bloqueo en memoria por cuenta antes de pedir conexión |
| 3 | `develop` del backend en rojo desde el 15/11 | Bomba de tiempo de las pruebas (reloj fijo en noviembre vs. hora real de la base) | backend [#31](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/31) (fusionado) |

Cómo repetirlo: `e2e/levantar.sh && node carga/preparar.mjs && carga/ejecutar.sh` (para una prueba rápida, `carga/ejecutar.sh 20s`).

## 2. Seguridad con OWASP ZAP (`seguridad/`)

Dos pasadas **pasivas** (sin ataques activos) con `seguridad/zap.sh`, imagen fijada por digest: baseline de la web y escaneo de
la API con su especificación OpenAPI (70 rutas). **Sin autenticación**: lo que está tras el login lo cubren las pruebas de
integración del backend (aislamiento por consultorio, autorización por rol), no ZAP.

**Resultado:** 0 `FAIL` y **0 hallazgos de riesgo medio o alto**. Primer informe (`2026-11-15_124308`): 5 avisos en la web
(3 de riesgo bajo) y 1 en la API. Tras corregir, informe final (`2026-11-15_125444`):

| Hallazgo | Riesgo | Clasificación | Motivo |
|---|---|---|---|
| Cross-Origin-Opener-Policy y Cross-Origin-Resource-Policy ausentes [90004] | Bajo | **Corregido** | `Caddyfile`: `Cross-Origin-Opener-Policy: same-origin` y `Cross-Origin-Resource-Policy: same-origin`. La regresión E2E (incluida la descarga del PDF) sigue en 12/12 |
| Cross-Origin-Embedder-Policy ausente [90004] | Bajo | **Aceptado** | Exigirlo puede romper la vista previa del PDF (`blob:`) y la app no usa `SharedArrayBuffer`; los otros dos encabezados ya aíslan el origen |
| Contenido almacenable en caché [10049] | Informativo | **Aceptado** | Son `assets/*.js` y `*.css` con hash en el nombre y `max-age=31536000`: es lo deseado. No contienen datos de usuario |
| Directivas de caché [10015] | Informativo | **Aceptado** | La página de inicio (`index.html`) lleva `no-cache` a propósito para tomar siempre la última versión |
| Comentarios sospechosos [10027] | Informativo | **Falso positivo** | Un comentario de React dentro del *bundle* («in response to some user interaction or state…»); no revela nada de la aplicación |
| Aplicación web moderna [10109] | Informativo | **Falso positivo** | Aviso de que es una SPA; no requiere acción |
| Respuestas 401 en la API (91), «Authentication Request Identified», «Non-Storable Content» | Informativo | **Esperado** | Rutas protegidas sin sesión, los endpoints de login y respuestas que no se guardan en caché |
| `/robots.txt` y `/sitemap.xml` responden 200 con la página de inicio | Informativo | **Aceptado** | Es el *fallback* de la SPA; no hay contenido sensible |

Cómo repetirlo: `e2e/levantar.sh && seguridad/zap.sh` (informes HTML, JSON y Markdown en `seguridad/reportes/`).
Nota técnica: ZAP (Java) no envía SNI para `localhost`, por eso el stack de pruebas sirve también `nutrisaas.localhost`.

## 3. Accesibilidad con axe (`e2e/tests/accesibilidad.spec.js`)

`@axe-core/playwright` 4.14.0 con las reglas WCAG 2.0/2.1 A y AA y las buenas prácticas; **cero violaciones críticas o serias**
en: login, pacientes, expediente, editor de plan, Mi suscripción y panel de administración (y su lista de consultorios).
Además, tres pruebas de teclado: login completo solo con teclado, foco atrapado en un modal (40 Tab y 40 Shift+Tab) con cierre por
Escape y devolución del foco, y navegación principal con Tab y Enter.

| # | Defecto | Gravedad axe | Arreglo |
|---|---|---|---|
| 1 | **Los modales no gestionaban el foco**: no lo recibían al abrirse, Tab escapaba y no volvía al cerrar (21 modales) | (prueba de teclado) | web [#27](https://github.com/CarlosDiazzz/nutrisaas-web/pull/27): `Modal.jsx` + 4 pruebas |
| 2 | **Contraste 4.44:1** (AA exige 4.5:1) del texto gris de las pestañas inactivas, y hasta 4.21:1 sobre otros fondos | Serio | web [#28](https://github.com/CarlosDiazzz/nutrisaas-web/pull/28): `--color-texto-suave: #646b78` + prueba de contraste de los tokens |

**Límites:** axe detecta solo una parte de los problemas de accesibilidad (se suele citar entre un tercio y la mitad); no se
probó con un lector de pantalla real (NVDA, VoiceOver, TalkBack) ni con zoom del 200 %, y la app móvil no se revisó con axe.
Queda como mejora para una iteración posterior.

## 4. Resumen de ramas y PR

| Repo | PR | Qué | Estado |
|---|---|---|---|
| backend | [#31](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/31) | Pruebas independientes de la fecha real | Fusionado |
| backend | [#32](https://github.com/CarlosDiazzz/nutrisaas-backend/pull/32) | Deadlock y pool en el login | Abierto, CI verde |
| web | [#27](https://github.com/CarlosDiazzz/nutrisaas-web/pull/27) | Foco accesible en los modales | Abierto, CI verde |
| web | [#28](https://github.com/CarlosDiazzz/nutrisaas-web/pull/28) | Contraste del texto suave | Abierto, CI verde |
| infra | (esta rama) | k6, ZAP, axe, cabeceras COOP/CORP | Abierto |

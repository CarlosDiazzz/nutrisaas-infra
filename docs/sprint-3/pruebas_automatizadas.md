# Pruebas automatizadas del Sprint 3

Cifras obtenidas con `./mvnw clean verify` (backend), `npm test` (web), `npm test` con Jest (móvil) y el recorrido de Playwright, el 19 de octubre de 2026, sobre `develop` con las seis historias fusionadas. Todas las cifras de backend son con `clean`, como acordó la retrospectiva del Sprint 2.

## 1. Conteo por tipo

| Tipo | Herramienta | Sprint 2 | Sprint 3 | Nuevas en el Sprint 3 |
|---|---|---|---|---|
| Unitarias de backend | JUnit 5, Mockito, WireMock (sin Spring ni base de datos) | 171 | **185** | +14 |
| Controladores | `@WebMvcTest` | 26 | **26** | 0 |
| Repositorio | `@DataJpaTest` + Testcontainers (PostgreSQL 18) | 16 | **16** | 0 |
| Integración de backend | `@PruebaDeIntegracion` (`@SpringBootTest` + MockMvc + Testcontainers) | 205 | **314** | +109 |
| **Total backend** | | 418 | **541** | **+123** |
| Web | Vitest + Testing Library + MSW (37 archivos) | 253 | **287** | +34 |
| Móvil | Jest + React Native Testing Library (19 suites) | — | **183** | +183 |
| **Total del proyecto** | | 671 | **1,011** | +340 |
| Extremo a extremo | Playwright contra el stack real | 4 recorridos | **6 recorridos** | +2 |

La clasificación se calculó por anotación de cada clase de prueba.

Recorridos de extremo a extremo (`nutrisaas-web/scripts/`), nuevos en este Sprint:

| Script | Qué recorre | Pasos verificados |
|---|---|---|
| `invitar-e2e.mjs` | Tarjeta «Aplicación móvil» sin cuenta; el modal propone el correo de contacto; el 409 por correo de otra cuenta; envío; correo en Mailpit; reenviar (el código anterior deja de servir); revocar; activar; «Restablecer acceso»; sin errores de JavaScript | 10 |
| `flujo-sprint3-e2e.mjs` | Invitar a Ana desde la web, código en Mailpit, activación, inicio y plan, registro de 67.3 kg, pestaña Progreso en la web, plan nuevo con su aviso en la bandeja y cierre de sesión (los pasos móviles usan las mismas peticiones HTTP que la app) | 9 |

Seguridad por rol, comprobada en vivo contra el stack local el 19 de octubre de 2026 con el OpenAPI de la API:

| Grupo de rutas | Combinaciones ruta-método | Esperado | Obtenido |
|---|---|---|---|
| `/api/paciente/**` | 11 | 401 sin token · 403 con token de nutriólogo | 11 de 11 |
| Rutas del personal | 56 | 403 con token de paciente · 401 sin token | 56 de 56 |

Además, `SeguridadPorRolIntegrationTest` recorre de forma automática todas las rutas registradas (paciente→personal, personal→paciente y sin sesión), y el aislamiento entre pacientes lo cubren `ProgresoIntegrationTest`, `RegistroPesoIntegrationTest`, `PlanMovilIntegrationTest` y `NotificacionesIntegrationTest`.

## 2. Cobertura

| Alcance | Instrucciones | Ramas | Líneas |
|---|---|---|---|
| Backend completo (JaCoCo) | **97.5 %** | **86.6 %** | **97.6 %** |
| Móvil (Jest, `--coverage`) | **94.8 %** | **91.5 %** | **95.1 %** |
| Web | — | — | — |

- Backend: sube respecto al Sprint 2 (líneas 97.5 %, ramas 84.9 %). `./mvnw verify` sigue fallando si `calculos.dominio` baja de 90 % (regla de JaCoCo en `pom.xml`). Reporte: `nutrisaas-backend/target/site/jacoco/index.html`.
- Móvil: cifras de instrucciones y ramas (funciones: 90.1 %).
- Web: **no se mide**; el proyecto no tiene configurado un proveedor de cobertura de Vitest. Queda como mejora (ver `retrospectiva.md`).

## 3. Pruebas del Sprint 3 por historia

| HU | Backend | Web | Móvil |
|---|---|---|---|
| HU-23 | `InvitacionIntegrationTest` 21, `MigracionesIntegrationTest` (+5 en total: V2_3, V3, `ux_invitaciones_pendiente`, un registro por día y V3_1 de HU-28) | `AplicacionMovilCard.test` 15 | `ActivarScreen.test` 9 |
| HU-24 | `JwtPacienteTest` 3, `SeguridadPorRolIntegrationTest` 3, `InicioPacienteIntegrationTest` 16, `InvitacionIntegrationTest` (login, refresh, logout) | — | `LoginScreen.test` 7, `SesionProvider.test` 9, `httpClient.test` 10, `InicioScreen.test` 13, `PerfilScreen.test` 15, `componentes.test` 16, `Boton.test` 4, `Campo.test` 3 |
| HU-25 | `PlanMovilIntegrationTest` 10, `PlanMovilBitacoraIntegrationTest` 2, `UnirNombresTest` 3 | — | `PlanScreen.test` 11 |
| HU-26 | `RegistroPesoIntegrationTest` 11 | — | `HojaRegistrarPeso.test` 13 |
| HU-27 | `ProgresoIntegrationTest` 15 | `ProgresoTab.test` 8, `progreso.test` 11 | `ProgresoScreen.test` 12, `GraficaPeso.test` 4, `fechas.test` 14 |
| HU-28 | `NotificacionesIntegrationTest` 16, `ProgresoSemanalIntegrationTest` 10, `ExpoPushAdaptadorTest` 8 | — | `AvisosScreen.test` 11, `registroPush.test` 11, `pushNativo.test` 9, `useRegistroPush.test` 5, `useAbrirNotificacion.test` 7 |

Ninguna prueba automática llama a internet: Expo se simula con WireMock en el backend, la API con un adaptador falso en el móvil (`adaptadorFalso`) y `expo-notifications` con mocks en `jest.setup.ts`. Las pruebas con reloj fijo usan `RelojFijoConfig` (lunes 15/03/2027 16:00 UTC) y `RelojLunesANuevesConfig` (15:00 UTC, las 9:00 de Oaxaca).

## 4. Valores de prueba de Ana: esperado contra obtenido

**Progreso** (serie de 12 puntos; hoy = 15/03/2027). Obtenido con `GET /api/paciente/progreso` en `ProgresoIntegrationTest`.

| Rango | Esperado | Obtenido | |
|---|---|---|---|
| Todo | inicio 72.4 · actual 67.3 · cambio −5.1 kg · 12 puntos (3 de consulta, 9 del paciente) | 72.4 · 67.3 · −5.1 · 12 | ✔ |
| 1 mes (desde 15/02/2027) | inicio 68.5 · actual 67.3 · −1.2 kg · 4 puntos | 68.5 · 67.3 · −1.2 · 4 | ✔ |
| 3 meses (desde 15/12/2026) | inicio 72.0 · −4.7 kg · 11 puntos (queda fuera la consulta del 14/12) | 72.0 · −4.7 · 11 | ✔ |

**Invitación y cuenta**

| Caso | Esperado | Obtenido | |
|---|---|---|---|
| Código en minúsculas y sin guion | Activa la cuenta | Activa | ✔ |
| Código guardado | Solo su SHA-256, nunca el código | Solo el hash | ✔ |
| Reenviar | El código anterior deja de servir | 400 con el mismo mensaje | ✔ |
| Código vencido, usado, revocado, de otro correo o inexistente | 400 «El código no es válido o ya venció.» | 400, mismo mensaje | ✔ |
| Correo de otra cuenta | 409 «Este correo ya tiene una cuenta en NutriSaaS.» | 409 | ✔ |
| 11.º intento fallido de la misma IP en 15 min | 429 | 429 | ✔ |
| Activación correcta | No consume el cupo de fallos | No lo consume | ✔ |
| Login móvil de un nutriólogo | 403 «Esta aplicación es para pacientes…» | 403 | ✔ |
| 5 intentos fallidos de login | Bloqueo de la cuenta | Bloqueada | ✔ |

**Plan y notificaciones**

| Caso | Esperado | Obtenido | |
|---|---|---|---|
| Lunes de Ana | «Leche descremada» con aviso de lactosa y «Almendras» con aviso de nuez | Ambos avisos | ✔ |
| Plan borrador, futuro, finalizado o plantilla | No se muestran | No se muestran | ✔ |
| Último registro 08/03; hoy lunes 15/03, 9:00 | Se envía el recordatorio | Se envía | ✔ |
| Ya registró el 15/03 | No se envía | No se envía | ✔ |
| Registro de hace 6 días | Cuenta como reciente (no se envía) | No se envía | ✔ |
| Dos ejecuciones simultáneas de la tarea | Un solo aviso | Un solo aviso | ✔ |
| Activar un plan con *rollback* | No se llama a Expo | No se llama | ✔ |
| Expo caído o lento (503, tiempo agotado, respuesta malformada) | La activación y la bandeja no se afectan | No se afectan | ✔ |
| Ticket `DeviceNotRegistered` | Se borra el dispositivo | Se borra | ✔ |
| Entrega del push en un teléfono real | El teléfono la recibe | **No probado** (sin Android ni emulador; iOS requiere Apple Developer) | — |

# Pruebas automatizadas del Sprint 4

Cifras obtenidas el **15 de noviembre de 2026** sobre `develop` de cada repositorio, con todo lo del Sprint fusionado hasta ese día: `./mvnw clean verify` (backend), `npm run lint`, `npm run test:cobertura` y `npm run build` (web), `npm run lint`, `npx tsc --noEmit` y `npx jest --coverage` (móvil) y la suite de Playwright de `nutrisaas-infra/e2e`. Todas las suites terminaron sin fallas. La clasificación del backend se calculó por la anotación de cada clase de prueba, como en el Sprint 3.

## 1. Conteo por tipo

| Tipo | Herramienta | Sprint 3 | Sprint 4 | Nuevas en el Sprint 4 |
|---|---|---|---|---|
| Unitarias de backend | JUnit 5, Mockito, WireMock (sin Spring ni base de datos) | 185 | **233** | +48 |
| Arquitectura | ArchUnit (`ArquitecturaAdminTest`) | 0 | **5** | +5 |
| Controladores | `@WebMvcTest` | 26 | **26** | 0 |
| Repositorio | `@DataJpaTest` + Testcontainers (PostgreSQL 18) | 16 | **16** | 0 |
| Integración de backend | `@PruebaDeIntegracion` (`@SpringBootTest` + MockMvc + Testcontainers) | 314 | **416** | +102 |
| **Total backend** | | 541 | **696** | **+155** |
| Web | Vitest + Testing Library + MSW (62 archivos) | 287 | **487** | +200 |
| Móvil | Jest + React Native Testing Library (20 suites) | 183 | **187** | +4 |
| **Total del proyecto (JVM, web y móvil)** | | 1,011 | **1,370** | +359 |
| Extremo a extremo (Playwright Test, `nutrisaas-infra/e2e`) | Stack de producción levantado en local | — | **12 pasos** + **9** de accesibilidad | +21 |
| Herramientas de infra | `node:test` (`usabilidad/`) | — | **13** | +13 |

Además, `respaldo/probar-rotacion.sh` hace 10 comprobaciones de la rotación 7/4/6 con fechas simuladas (el workflow `publicar-respaldo.yml` las corre en cada cambio de `respaldo/`) y `produccion/prueba-de-humo.sh` hace 11 comprobaciones de solo lectura más el login de un usuario de humo (lo corre `desplegar.sh`). No forman parte de los totales de arriba.

### Extremo a extremo y herramientas nuevas

| Qué | Cómo se corre | Qué verifica | Resultado |
|---|---|---|---|
| `e2e/tests/regresion.spec.js` | `e2e/levantar.sh && cd e2e && npx playwright test` | El recorrido de los cuatro Sprints en 12 pasos: registro y prueba de 30 días, Ana con su expediente, cita y recordatorio por correo, consulta con mediciones, requerimiento, alimento y plan con PDF, invitación y app móvil (peticiones HTTP), progreso, pago del administrador, consultorio vencido en solo lectura y renovación | **12 de 12**, tres corridas seguidas desde un stack limpio (≈ 35 s cada una) |
| `e2e/tests/accesibilidad.spec.js` | igual | axe (WCAG 2.1 A y AA y buenas prácticas) en login, pacientes, expediente, editor de plan, Mi suscripción y panel del administrador, más tres pruebas de teclado y foco | **9 de 9**: cero violaciones críticas o serias |
| `carga/` (k6) | `carga/ejecutar.sh` | 50 usuarios virtuales, 5 minutos; umbrales p95 < 500 ms y errores < 1 % | **11 220 peticiones, 0 errores, p95 30.6 ms** (login 119 ms) |
| `seguridad/zap.sh` (OWASP ZAP) | `seguridad/zap.sh` | Baseline de la web y escaneo pasivo de la API con su OpenAPI | **0 hallazgos de riesgo medio o alto** |
| `produccion/desplegar.sh` (a mano, con imágenes locales) | ver `docs/operacion/despliegue.md` | Versión buena, versión rota (revierte y sale con 1), prueba de humo fallida (revierte) y versión mal escrita (rechazada con 2) | 4 de 4 casos correctos |
| `respaldo/restaurar.sh` (a mano) | ver `docs/operacion/respaldos.md` | Respaldo, borrado del volumen, restauración y verificación; llave equivocada y archivo alterado fallan | Ver «Simulacro» abajo |

El detalle de la carga, de ZAP (con la clasificación de cada aviso) y de axe está en [`pruebas/rendimiento-seguridad-accesibilidad.md`](pruebas/rendimiento-seguridad-accesibilidad.md).

> **Limitaciones.** Todo se corrió en local sobre la misma máquina (generador de carga y stack juntos), sin servidor de producción ni URL pública. ZAP no fue autenticado. El workflow `e2e.yml` y el `desplegar` **no se han ejecutado en GitHub** (el primero necesita el *secret* `REPOS_TOKEN` y el segundo un servidor). Axe detecta solo una parte de los problemas de accesibilidad; no se probó con lector de pantalla.

### Seguridad por rol

El aislamiento entre roles lo cubren pruebas automáticas que recorren las rutas del API: `SeguridadPorRolIntegrationTest` (paciente contra personal y sin sesión) y `SeguridadDeLosTresRolesIntegrationTest` (8 pruebas: nutriólogo, paciente y administrador entre sí). `SoloLecturaEnTodasLasRutasIntegrationTest` (3) recorre **todas** las rutas de escritura del nutriólogo con el consultorio vencido. La matriz en vivo de 4 tokens × todas las rutas contra el stack **no se ejecutó en esta fase** (corresponde a la verificación integral de la sección 4F).

## 2. Cobertura

| Alcance | Instrucciones / sentencias | Ramas | Líneas | Funciones |
|---|---|---|---|---|
| Backend completo (JaCoCo) | **97.4 %** | **87.1 %** | **97.5 %** | 96.8 % |
| Móvil (Jest, `--coverage`) | **94.9 %** | **91.2 %** | **95.2 %** | 90.2 % |
| Web (Vitest, v8) | **79.1 %** | **81.3 %** | **78.6 %** | 75.1 % |

- **Backend:** prácticamente igual al Sprint 3 (97.5 % de instrucciones, 86.6 % de ramas y 97.6 % de líneas) aunque se agregaron 155 pruebas y dos módulos grandes. Cobertura de **líneas** de lo nuevo: `suscripciones` dominio 99 %, servicios 96 % y filtro 100 %; `admin` servicios 99 % y controladores 100 %. `./mvnw verify` sigue fallando si `calculos.dominio` baja de 90 %. Reporte: `nutrisaas-backend/target/site/jacoco/index.html`.
- **Móvil:** estable respecto al Sprint 3 (94.8 %, 91.5 % y 95.1 %).
- **Web:** **primera medición registrada** (el Sprint 3 no la tenía configurada; se agregó en la Fase 0 de la sección 4A con `@vitest/coverage-v8`, web #22). Sin umbral mínimo todavía; es la cobertura más baja del proyecto y queda como mejora.

## 3. Pruebas del Sprint 4 por historia

| HU | Backend | Web | Móvil |
|---|---|---|---|
| HU-30 | `SuscripcionIntegrationTest` 18, `CalculadoraSituacionTest` 19, `SituacionSuscripcionServiceCacheTest` 5, `SoloLecturaEnTodasLasRutasIntegrationTest` 3 | `SuscripcionTab.test` 14, `acciones.test` 18, `BannerSuscripcion.test` 9, `ModalSuscripcionVencida.test` 6, `BotonEscritura.test` 4, `situaciones.test` 3, `planesSuscripcion.test` 3 | — |
| HU-29 | `AdminPanelIntegrationTest` 44, `AdministradorIntegrationTest` 13, `SeguridadDeLosTresRolesIntegrationTest` 8, `PrimerAdministradorRunnerTest` 8, `ArquitecturaAdminTest` 5 | `ConsultoriosPage.test` 17, `ConsultorioDetallePage.test` 15, `RegistrarPagoModal.test` 14, `PlanesSuscripcionPage.test` 12, `PanelPage.test` 10, `pagos.test` 7, `BitacoraAdminPage.test` 6, `GraficaBarras.test` 4, `formatos.test` 4 | — |
| HU-32 (y 4C) | `ProduccionPropertiesTest` 16, `PerfilProdIntegrationTest` 5, `ProxyDeConfianzaIntegrationTest` 1 | — | `appConfig.test` 4 (el APK de producción exige `https://`) |
| HU-31 | `LoginConcurrenteIntegrationTest` 2 (deadlock y pool), `AuthIntegrationTest` (ajustado) | `Modal.test` 4 (foco), `contrasteTokens.test` 8 (contraste AA) | — |
| HU-33 | — | — | `respaldo/probar-rotacion.sh` (10 comprobaciones) |

El resto de las +155 pruebas del backend (8) se reparte en clases que ya existían y no se desglosó. Ninguna prueba automática llama a internet: Expo se simula con WireMock, el correo con un enviador de prueba y Mailpit en el recorrido de extremo a extremo.

## 4. Valores de prueba del contexto: esperado contra obtenido

«Hoy» fijo en la suite: **08/11/2026 10:00, America/Mexico_City**. Los seis consultorios de la tabla del contexto (NutriSalud, Nutrición Integral Mitla, Consultorio Vida Sana, Clínica Alimenta, NutriFit Huatulco y Bienestar Etla) los arma el *fixture* `EscenarioSuscripcion`/`EscenarioAdmin`. Cada resultado esperado tiene su prueba; todas pasan.

| # | Resultado esperado | Obtenido | Prueba |
|---|---|---|---|
| 1 | **Panel:** activos 4 (3 de pago y 1 de prueba); ingreso mensual recurrente **$1,697.00** (499 + 299 + 899; Etla no cuenta); por vencer 2 (Mitla y Vida Sana); suspendidos o vencidos 2 (NutriFit y Etla) | **Idéntico** | `AdminPanelIntegrationTest.elPanelDeberiaMostrarLasMetricasDeLaTablaDeValoresDePrueba` y `elIngresoMensualNoDeberiaContarLaPruebaLaVencidaNiLaSuspendida` |
| 2 | **Pago a NutriSalud** (1 mes, Profesional, transferencia «SPEI 8827331»): se crea `[2026-12-01, 2027-01-01)`, se muestra «01/12/2026 – 31/12/2026», monto propuesto $499.00, sigue `AL_CORRIENTE` y vence el 31/12/2026 | **Idéntico** | `AdminPanelIntegrationTest.registrarElPagoDeNutriSaludDeberiaCrearElPeriodoDelPrimeroDeDiciembre` (backend) y `RegistrarPagoModal.test` / `ConsultorioDetallePage.test` (la fecha con el formato de la interfaz, web) |
| 3 | **Pago a NutriFit** (vencida): se crea `[2026-11-08, 2026-12-08)` y un `POST /api/pacientes` que respondía 403 `SUSCRIPCION_VENCIDA` responde 201 | **Idéntico** | `AdminPanelIntegrationTest.elPagoDeNutriFitDeberiaEmpezarHoyYHabilitarLaEscrituraDeInmediato` |
| 4 | **Solo lectura de NutriFit:** `GET /api/pacientes` 200; `POST /api/pacientes`, `PUT` de un expediente y activar un plan 403 `SUSCRIPCION_VENCIDA`; su paciente hace `PUT /api/paciente/registros/2026-11-08` → 200 | **Idéntico** | `SuscripcionIntegrationTest.nutriFitVencidaDeberiaConsultarPeroNoEscribirYSuPacienteSeguirUsandoLaApp` y `SoloLecturaEnTodasLasRutasIntegrationTest` (3) |
| 5 | **Límite de Vida Sana** (Básico, 30 activos): el paciente 31 → 409 `LIMITE_PACIENTES`; tras una baja, el alta → 201; dos altas concurrentes con 29 activos → exactamente un 201 y un 409 | **Idéntico** | `elPacienteTreintaYUnoDeVidaSanaDeberiaResponder409YLaBajaDeUnoLiberaElCupo`, `dosAltasSimultaneasConVeintinueveActivosDeberianDarExactamenteUn201YUn409` y `variasAltasSimultaneasNuncaDeberianPasarseDelLimite` |
| 6 | **Cambiar a NutriSalud a Básico** (142 > 30) → 409; **a Clínica** la deja con `[2026-11-08, 2026-12-01)` Clínica y cancela el periodo anterior | **Idéntico** | `AdminPanelIntegrationTest.cambiarNutriSaludABasicoDeberiaResponder409PorqueTiene142PacientesYElLimiteEs30` y `cambiarNutriSaludAClinicaDeberiaDejarElPeriodoDeHoyAlPrimeroDeDiciembreYCancelarElAnterior` |
| 7 | **Etla (suspendida):** el login de su nutrióloga → 403 con el mensaje de suspensión; su paciente sigue entrando a la app; al reactivar, el login funciona | **Idéntico** | `SuscripcionIntegrationTest.unConsultorioSuspendidoNoDeberiaEntrarNiRenovarPeroSuPacienteSiYAlReactivarVuelveAEntrar` y `AdminPanelIntegrationTest.suspenderDeberiaBloquearALaNutriologaPeroNoAlPacienteYReactivarDevolverleElAcceso` |
| 8 | **Avisos por correo:** Vida Sana recibe el de 7 días el 07/11 y el de 1 día el 13/11; correr la tarea dos veces el mismo día no duplica el correo | **Idéntico** | `SuscripcionIntegrationTest.vidaSanaDeberiaRecibirElAvisoDeSieteDiasElSieteYElDeUnDiaElTrece` y `elAvisoSoloSaleALasOchoDeLaZonaHorariaDelConsultorio` |
| 9 | **Consultorio nuevo registrado el 08/11/2026:** prueba Profesional `[2026-11-08, 2026-12-08)` y situación `PRUEBA` | **Idéntico** | `SuscripcionIntegrationTest.unConsultorioRegistradoElOchoDeNoviembreDeberiaTenerPruebaProfesionalDeTreintaDias` |

### Simulacro de restauración (HU-33)

| Paso | Resultado |
|---|---|
| Respaldo de la base de demostración (686 pacientes, 32 tablas) | 138 KB cifrados con `age`, 1–2 s |
| Verificación en un PostgreSQL temporal (15/11/2026, captura `capturas/simulacro_restauracion.png`) | **Correcta en 4 s**: Flyway 4.1 sin migraciones fallidas, 0 llaves foráneas sin validar y los conteos de las 32 tablas coinciden con el manifiesto |
| Llave equivocada | Falla: `no identity matched any of the recipients` (código 4) |
| Archivo alterado | Falla por la suma de verificación (código 3) |
| **Siniestro completo** (11/11/2026): se borra el volumen de la base y se restaura sobre producción | App funcionando de nuevo en **30 s**; Ana, su plan y los 8 periodos de suscripción idénticos (`docs/operacion/respaldos.md`, sección 5) |
| Respaldo real a Backblaze B2 (14/11/2026) | 3 archivos subidos y verificados; la restauración desde B2 con la llave privada real queda como primer ejercicio mensual |

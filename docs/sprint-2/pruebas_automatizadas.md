# Pruebas automatizadas del Sprint 2

Cifras obtenidas con `./mvnw clean verify` (backend), `npm test` (web) y los recorridos de Playwright, el 16 de octubre de 2026.

> **Corrección a un resumen anterior.** Hasta la sección 2E se informó 432 pruebas de backend: incluía 14 resultados obsoletos de `ImcTest` (la clase que se movió a `CalculadoraImcTest` en la sección 2B y quedó en `target/`). El total real, con `clean`, es **418**.

## 1. Conteo por tipo

| Tipo | Herramienta | Pruebas |
|---|---|---|
| Unitarias de backend | JUnit 5, Mockito, WireMock (sin Spring ni base de datos para el dominio) | **171** |
| Controladores | `@WebMvcTest` | **26** |
| Repositorio | `@DataJpaTest` + Testcontainers (PostgreSQL 18) | **16** |
| Integración de backend | `@SpringBootTest` + MockMvc + Testcontainers | **205** |
| **Total backend** | | **418** |
| Web | Vitest + Testing Library + MSW (34 archivos) | **253** |
| Extremo a extremo | Playwright contra el stack real (4 scripts, 4 recorridos) | ver abajo |

Recorridos de extremo a extremo (`nutrisaas-web/scripts/`):

| Script | Qué recorre | Pasos verificados |
|---|---|---|
| `flujo-e2e.mjs` (Sprint 1) | Registro, pacientes, consultas, agenda y recordatorios | 22 |
| `menu-e2e.mjs` | Arrastrar «Aguacate» a la Comida del lunes (aceites 0/2 → 1/2), guardado tras recargar y botón «Agregar» con teclado | 6 |
| `pdf-e2e.mjs` | Vista previa, descarga del PDF (`application/pdf`, más de 0 bytes), activación, solo lectura y «Duplicar para editar» | 7 |
| `flujo-sprint2-e2e.mjs` | Sesión, Ana, nuevo plan, requerimiento, distribución, menú del lunes, copiar a martes–viernes, activar, PDF, guardar como plantilla y usarla con Jorge | 13 |

## 2. Cobertura (JaCoCo)

| Alcance | Líneas | Ramas |
|---|---|---|
| Backend completo | **97.5 %** | **84.9 %** |
| Paquete `calculos.dominio` | **100 %** | **97.7 %** |

`./mvnw verify` falla si `calculos.dominio` baja de 90 % en líneas o ramas (regla de JaCoCo en `pom.xml`). Reporte: `nutrisaas-backend/target/site/jacoco/index.html`.

## 3. Pruebas del Sprint 2 por historia

| HU | Backend | Web |
|---|---|---|
| HU-14 | `CalculadoraImcTest` 20, `CalculadoraEdadTest` 2 | `RequerimientoPaso.test` |
| HU-15 | `FormulasGebTest` 16, `CalculoRequerimientoIntegrationTest` 10 | `RequerimientoPaso.test` 11, `requerimiento.test` 4 |
| HU-16 | `DistribucionMacrosTest` 21 | `RequerimientoPaso.test` |
| HU-17 | `AlimentoRepositoryTest` 16, `CatalogoControllerTest` 7, `CatalogoIntegrationTest` 12 | `AlimentosPage.test` 10 |
| HU-18 | `CalculadoraDistribucionTest` 5, `PlanIntegrationTest` 11 | `DistribucionPaso.test` 10, `distribucion.test` 8, `PlanesPacienteTab.test` 6, `PlanEditorPage.test` 8 |
| HU-19 | `MenuIntegrationTest` 13, `ReglasAlergenosTest` 7, `FormatoPorcionTest` 19 | `MenuPaso.test` 13, `menu.test` 18, `menuUi.test` 7, `planesUi.test` 8 |
| HU-20 | `PlantillaIntegrationTest` 11 | `PlanesPage.test` 10 |
| HU-21 | `PlanPdfIntegrationTest` 5 | `VistaPreviaPaso.test` 8, `vistaPrevia.test` 5 |
| HU-22 | `AdaptadoresExternosTest` 20, `BuscadorExternoTest` 2, `ImportarAlimentosIntegrationTest` 20, `CatalogoExternoControllerTest` 5, `CalculadoraPorcionEquivalenteTest` 14, `MigracionesIntegrationTest` 13 | `AgregarAlimentoModal.test` 9 |
| Transversal | `SeguridadSprint2IntegrationTest` 3 (401 en 27 endpoints, `@PreAuthorize` en todos los controladores, 404 entre consultorios) | — |

Ninguna prueba automática llama a internet: las fuentes externas se simulan con respuestas reales guardadas (WireMock en backend, MSW en web).

## 4. Valores de prueba de Ana y Jorge: esperado contra obtenido

Obtenido con `POST /api/calculos/requerimiento` sobre el stack real (16 de octubre de 2026).

**Ana López Ruiz** (mujer, 31 años, 68.5 kg, 162.0 cm, factor 1.55)

| Cálculo | Esperado | Obtenido | |
|---|---|---|---|
| IMC | 26.1, preobesidad | 26.1 · Preobesidad | ✔ |
| GEB Mifflin-St Jeor | 1,381.5 | 1,381.5 | ✔ |
| GEB Harris-Benedict revisada | 1,448.7 | 1,448.7 | ✔ |
| GEB Harris-Benedict | 1,464.9 | 1,464.9 | ✔ |
| GET (Mifflin × 1.55) | 2,141.3 | 2,141.3 | ✔ |
| Plan de 1,600 kcal, P 20 %, L 30 % | HC 50 %; 80.0 g P, 53.3 g L, 200.0 g HC | HC 50.0 %; 80.0 / 53.3 / 200.0 g (320 / 480 / 800 kcal) | ✔ |
| Diferencia contra el GET | 1,600 − 2,141.3 = −541.3 | −541.3 | ✔ |
| Distribución de la pantalla | 1,607.5 kcal; P 84.5; L 52; HC 195 | 1,607.5; 84.5; 52; 195 | ✔ |
| Adecuación | 100.5 / 105.6 / 97.5 / 97.5 % | 100.5 / 105.6 / 97.5 / 97.5 % | ✔ |
| Energía por tiempo | 440 / 130 / 550 / 117.5 / 370 | 440 / 130 / 550 / 117.5 / 370 | ✔ |

**Jorge Santiago Cruz** (hombre, 40 años, 80.0 kg, 175.0 cm)

| Cálculo | Esperado | Obtenido | |
|---|---|---|---|
| GEB Mifflin-St Jeor | 1,698.8 (1,698.75) | 1,698.8 | ✔ |
| GEB Harris-Benedict | 1,772.0 (1,771.9785) | 1,772.0 | ✔ |
| GEB Harris-Benedict revisada | 1,772.9 (1,772.867) | 1,772.9 | ✔ |

Los valores sin redondear (1,698.75, 1,771.9785 y 1,772.867) se comprueban en `FormulasGebTest`; el redondeo a un decimal ocurre solo al presentar.

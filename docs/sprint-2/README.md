# Sprint 2 — Cálculos nutricionales y planes de alimentación

## Objetivo

Que el nutriólogo pueda calcular el requerimiento energético de un paciente, repartirlo en equivalentes del SMAE por tiempo de comida, armar el menú semanal arrastrando alimentos, guardar planes como plantillas y entregar el plan en PDF. Alcance: backend, web e infra (la app móvil no se toca).

## Historias terminadas (47 puntos)

| HU | Historia | Puntos |
|---|---|---|
| HU-14 | Cálculo automático de IMC | 3 |
| HU-15 | Cálculo del gasto energético (Harris-Benedict, Mifflin-St Jeor) | 5 |
| HU-16 | Distribución de macronutrientes | 3 |
| HU-17 | Catálogo de alimentos equivalentes SMAE | 8 |
| HU-18 | Distribución de equivalentes por tiempo de comida | 5 |
| HU-19 | Constructor de menús de arrastrar y soltar | 8 |
| HU-20 | Plantillas de menú reutilizables | 5 |
| HU-21 | Exportar plan de alimentación a PDF | 5 |
| HU-22 | Importar alimentos desde bases abiertas (USDA FoodData Central y Open Food Facts) | 5 |
| | **Total** | **47** |

## Cambios de alcance

| Fecha | Cambio | Puntos | Motivo |
|---|---|---|---|
| 16 de octubre de 2026 | Se agrega **HU-22**: buscar alimentos en bases de datos abiertas (USDA FoodData Central y Open Food Facts) e importarlos al catálogo del consultorio, con su porción equivalente calculada | +5 (el Sprint pasa de 42 a **47** puntos) | El catálogo de desarrollo tiene unos 38 alimentos capturados a mano y el SMAE completo tiene derechos de autor. El usuario quiere más variedad sin capturar cada alimento. La retrospectiva lo retoma |

## Ramas fusionadas a `develop`

Fusiones `--no-ff` hechas el 15 y 16 de octubre de 2026. No se abrieron solicitudes de integración (PR) en GitHub `[COMPLETAR: abrirlas retroactivamente si la rúbrica lo exige]`.

| HU | Backend (`nutrisaas-backend`) | Web (`nutrisaas-web`) | Infra (`nutrisaas-infra`) |
|---|---|---|---|
| HU-17 | `feature/HU-17-catalogo-smae` | `feature/HU-17-catalogo-smae` | — |
| HU-22 | `feature/HU-22-importar-alimentos` | `feature/HU-22-importar-alimentos` | `feature/HU-22-modelo-alimentos`, `feature/HU-22-config-fuentes`, `feature/HU-22-capturas` |
| HU-14, HU-15, HU-16 | `feature/HU-15-gasto-energetico` | `feature/HU-18-distribucion-equivalentes` | — |
| HU-18 | `feature/HU-18-distribucion-equivalentes` | `feature/HU-18-distribucion-equivalentes` | `feature/HU-18-capturas` |
| HU-19 | `feature/HU-19-constructor-menu` | `feature/HU-19-constructor-menu` | `feature/HU-19-capturas` |
| HU-20 | `feature/HU-20-plantillas` | `feature/HU-20-plantillas` | `feature/HU-20-capturas` |
| HU-21 | `feature/HU-21-pdf-plan` | `feature/HU-21-pdf-plan` | `feature/HU-21-capturas` |
| Cierre | `fix/HU-sprint2-cierre` | `fix/HU-sprint2-cierre`, `feature/capturas-reales-sprint2`, `docs/diagramas` | `docs/sprint-2` |

Versión publicada: **v0.2.0** en los tres repositorios (ver `CHANGELOG.md` de cada uno).

## Cómo probar

1. **Levantar todo** (desde `nutrisaas-infra`, con un `.env` basado en `.env.example`):

   ```bash
   docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --build
   ```

   Web en `http://localhost:5173`, API en `http://localhost:8082` (según `BACKEND_PORT`), correo de prueba en `http://localhost:8025`. Para importar alimentos define `FDC_API_KEY` (llave gratuita en <https://fdc.nal.usda.gov/api-key-signup>) y `OFF_CONTACTO` (un correo); sin ellos las fuentes aparecen como «no configuradas» y el resto funciona igual.
2. **Entrar** con `demo@nutrisalud.mx` / `Demo-nutrisaas-2027`. Ana López Ruiz necesita una consulta con peso y talla para calcular su plan (Pacientes → Ana → «Nueva consulta»: 68.5 kg y 162.0 cm).
3. **Recorrido sugerido:** Pacientes → Ana → pestaña **Planes** → «Nuevo plan» → paso 1 (requerimiento) → paso 2 (distribución) → paso 3 (menú) → paso 4 (vista previa, PDF y activar). También **Planes de alimentación** en el menú lateral (plantillas) y **Alimentos SMAE** (catálogo e importar de USDA).
4. **Pruebas automáticas:**

   ```bash
   cd nutrisaas-backend && ./mvnw clean verify          # 418 pruebas + regla de cobertura de JaCoCo
   cd nutrisaas-web && npm run lint && npm test && npm run build   # 253 pruebas
   cd nutrisaas-web && node scripts/flujo-sprint2-e2e.mjs           # recorrido completo por la interfaz (stack en marcha)
   ```

   Otros recorridos: `scripts/menu-e2e.mjs` (arrastrar y soltar), `scripts/pdf-e2e.mjs` (PDF y activación).
5. **Capturas reales:** `node scripts/capturas-reales.mjs` (stack en marcha).

## Contenido de esta carpeta

| Archivo | Qué es |
|---|---|
| [`codificacion.md`](codificacion.md) | Clases principales por HU y cinco fragmentos con su principio SOLID o patrón |
| [`pruebas_aceptacion.md`](pruebas_aceptacion.md) | PA-14 a PA-22 con Dado/Cuando/Entonces, datos, esperado y obtenido |
| [`pruebas_automatizadas.md`](pruebas_automatizadas.md) | Conteo por tipo, cobertura y valores de Ana y Jorge |
| [`retrospectiva.md`](retrospectiva.md) | Puntos, velocidad, qué salió bien, qué mejorar y acuerdos |
| [`diagramas/`](diagramas/) | Diagramas de clases (`calculos` y `planes`) y de secuencia (activar plan), en Mermaid y PNG |
| [`capturas/`](capturas/) | Capturas reales de las pantallas del Sprint con los datos de Ana |
| [`comparaciones/`](comparaciones/) | Diseño y pantalla real lado a lado |

## Capturas

| Pantalla | Archivo |
|---|---|
| Alimentos SMAE | `capturas/alimentos_smae.png` |
| Importar alimento (USDA, simulado) | `capturas/importar_alimento.png` |
| Requerimiento (paso 1) | `capturas/plan_requerimiento.png` |
| Distribución (paso 2) | `capturas/plan_distribucion.png` |
| Menú (paso 3) | `capturas/plan_menu.png` |
| Vista previa (paso 4) | `capturas/plan_pdf.png` |
| Listado de planes | `capturas/planes_lista.png` |
| Primera página del PDF | `capturas/pdf_pagina1.png` |

## Diferencias de diseño pendientes

Todas son menores y están en las comparaciones lado a lado:

1. El catálogo se muestra en orden alfabético (el diseño usa un orden de ejemplo), por eso «AOA moderado» aparece antes que «AOA muy bajo».
2. Los alimentos de un tiempo del menú se listan por nombre: el orden no se guarda (no hay columna de orden).
3. Los chips de grupo muestran los 8 grupos del SMAE (el diseño muestra 6).
4. Los campos numéricos del navegador usan el separador decimal de la configuración regional (`1,55`, `0,5`) y sin separador de miles (`1600`).
5. Se agregó el campo «Nombre del plan» al paso 1 (el diseño no lo muestra, pero la franja del plan lo usa).
6. Los iconos son los de `lucide-react`; las imágenes de diseño usan glifos de texto.
7. El estado «arrastrando» del menú (borde discontinuo) se ve solo durante el arrastre.
8. El nombre de la fórmula revisada dice «Roza y Shizgal, 1984» (el diseño solo «1984»).

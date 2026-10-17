# Retrospectiva del Sprint 2

> Documento base para el Capítulo IV (Iteración 2). Los datos que solo conoce el equipo (fechas reales de la ceremonia y opiniones) están marcados con `[COMPLETAR]`.

## 1. Datos del Sprint

| Dato | Valor |
|---|---|
| Objetivo | Calcular el requerimiento de un paciente, repartirlo en equivalentes del SMAE, armar el menú semanal arrastrando alimentos, guardar plantillas y entregar el plan en PDF |
| Periodo del Sprint | `[COMPLETAR]` (el código se desarrolló entre el 15 y el 16 de octubre de 2026) |
| Planning / Review / Retrospectiva | `[COMPLETAR]` |
| Equipo | 3 personas + Claude Code `[COMPLETAR roles y asistencia]` |

## 2. Puntos comprometidos contra terminados

| HU | Historia | Puntos | Estado |
|---|---|---|---|
| HU-14 | Cálculo automático de IMC | 3 | Terminada |
| HU-15 | Cálculo del gasto energético | 5 | Terminada |
| HU-16 | Distribución de macronutrientes | 3 | Terminada |
| HU-17 | Catálogo de alimentos equivalentes SMAE | 8 | Terminada |
| HU-18 | Distribución de equivalentes por tiempo de comida | 5 | Terminada |
| HU-19 | Constructor de menús de arrastrar y soltar | 8 | Terminada |
| HU-20 | Plantillas de menú reutilizables | 5 | Terminada |
| HU-21 | Exportar plan de alimentación a PDF | 5 | Terminada |
| | **Comprometidos al inicio** | **42** | **42 terminados** |
| HU-22 | Importar alimentos desde bases de datos abiertas (agregada durante el Sprint) | 5 | Terminada |
| | **Total con el cambio de alcance** | **47** | **47 terminados (100 %)** |

**Cambio de alcance:** el 16 de octubre de 2026 se agregó HU-22 (+5 puntos) porque el catálogo de desarrollo tiene unos 38 alimentos y el SMAE completo tiene derechos de autor; el equipo quería más variedad sin capturar cada alimento a mano. La decisión quedó en `README.md`, sección «Cambios de alcance». `[COMPLETAR: quién la aprobó y en qué reunión]`.

## 3. Velocidad

| Sprint | Puntos comprometidos | Puntos terminados | Historias |
|---|---|---|---|
| Sprint 1 | 42 | 42 | HU-05 a HU-13 (9) |
| Sprint 2 | 42 + 5 agregados = 47 | 47 | HU-14 a HU-22 (9) |

La velocidad subió de 42 a 47 puntos (+12 %). Se terminaron nueve historias en cada Sprint. Con dos Sprints, la velocidad de referencia para planear el Sprint 3 es de **42 a 47 puntos** `[COMPLETAR: capacidad real del equipo para el Sprint 3]`.

## 4. Qué salió bien

- **Las reglas viven en un dominio puro y probado.** `calculos.dominio` no depende de Spring ni de JPA, tiene 100 % de líneas cubiertas y una regla de JaCoCo (≥ 90 %) que hace fallar la construcción. Los valores de Ana y Jorge del contexto se convirtieron en pruebas desde el primer día, y las pantallas de diseño usan los mismos números.
- **El modelo de datos de la Iteración 1 aguantó el Sprint.** Las tablas de `V2` (planes, distribución, menú) se usaron sin cambios; la única migración nueva (`V2_2`) fue por HU-22.
- **La base de datos protege lo importante.** Un solo plan vigente por paciente (`planes_un_vigente`), el aislamiento por consultorio y los CHECK de los alimentos importados se comprueban con Testcontainers, no solo en el servicio.
- **Un diseño de referencia por pantalla.** Comparar las capturas reales con las imágenes de `sprint2/diseno/` dejó pocas diferencias y todas explicadas (ver `comparaciones/`).
- **Pruebas de extremo a extremo reales.** Los recorridos con Playwright contra el stack completo encontraron dos errores que las pruebas unitarias no veían: el sensor de teclado de arrastre capturaba la tecla Enter del botón «Agregar» y la tarjeta arrastrable anidaba un botón dentro de otro.
- **Las fuentes externas nunca rompen la aplicación.** Límite de peticiones, cortacircuitos, tiempo máximo de 5 s y caché de 24 h; cualquier falla responde 503 y ninguna prueba llama a internet.

## 5. Qué mejorar

- **Las compilaciones de Docker son lentas** (descarga de dependencias de Maven por una red lenta). Se resolvió localmente construyendo el jar fuera de la imagen; falta cachear dependencias en el `Dockerfile` o en el CI. El `Dockerfile` multi-etapa del backend sigue sin verificarse de punta a punta.
- **Solo hay datos de desarrollo del SMAE** (38 alimentos). Hasta resolver los derechos de la editorial, el catálogo oficial no se puede cargar.
- **El orden del menú no se guarda** (no hay columna de orden): se muestra por nombre. Reordenar dentro de un tiempo es solo visual.
- **No se abrieron solicitudes de integración (PR) en GitHub.** Las fusiones a `develop` se hicieron con `--no-ff` en local y se subieron con `git push`; para la rúbrica del curso conviene abrirlas retroactivamente o volver al flujo con PR y revisión `[COMPLETAR]`.
- **Se detectó tarde que el conteo de pruebas incluía resultados obsoletos** (14 pruebas de una clase movida). Conviene usar siempre `clean verify` para informar cifras.
- **Una decisión pendiente con el equipo:** un disparador en la base que impida que un menú use un alimento de otro consultorio (hoy lo valida el servicio y lo cubre una prueba de aislamiento).
- **El diagrama relacional `relacional_v2_nutricional.png` no se regeneró** (falta Graphviz en la máquina de desarrollo); el DBML sí está actualizado.

## 6. Acuerdos para el Sprint 3

| Acuerdo | Responsable | Fecha |
|---|---|---|
| Resolver con la editorial los derechos del contenido oficial del SMAE (pregunta abierta §12 del análisis del modelo) | `[COMPLETAR]` | `[COMPLETAR]` |
| Abrir PR por historia y repositorio hacia `develop` con una revisión aprobada, como dice `CONVENCIONES.md` | `[COMPLETAR]` | `[COMPLETAR]` |
| Informar siempre las cifras de pruebas con `./mvnw clean verify` | `[COMPLETAR]` | `[COMPLETAR]` |
| Cachear las dependencias de Maven en el `Dockerfile` y verificar la construcción completa | `[COMPLETAR]` | `[COMPLETAR]` |
| Decidir si se agrega el disparador de aislamiento en `menu_alimentos` | `[COMPLETAR]` | `[COMPLETAR]` |

## 7. Opiniones del equipo

| Persona | Qué funcionó | Qué cambiaría |
|---|---|---|
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |

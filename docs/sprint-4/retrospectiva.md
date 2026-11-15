# Retrospectiva del Sprint 4

> Documento base para el Capítulo IV (Iteración 4) y cierre del proyecto. Los datos que solo conoce el equipo (fechas reales de las ceremonias y opiniones) están marcados con `[COMPLETAR]`. **Este Sprint no cerró todas sus historias:** el documento lo dice con cifras y no lo disimula.

## 1. Datos del Sprint

| Dato | Valor |
|---|---|
| Objetivo | Que NutriSaaS funcione como un servicio real: administrador de la plataforma, suscripciones con solo lectura al vencer, producción con HTTPS y respaldos cifrados, app distribuible y todo probado y documentado. Es el **último Sprint** (termina en `v1.0.0`) |
| Periodo del Sprint | `[COMPLETAR]` (el código se desarrolló entre el 9 y el 15 de noviembre de 2026, según las fechas de los pull requests) |
| Planning / Review / Retrospectiva | `[COMPLETAR]` |
| Equipo | 3 personas + Claude Code `[COMPLETAR roles y asistencia]` |
| Decisiones del equipo durante el Sprint | No desplegar en la nube todavía (sin compras ni cuentas nuevas): «producción» se ensayó en local con el mismo `docker-compose.prod.yml`. No hay teléfono Android en el equipo. Las sesiones de usabilidad las conduce el equipo |

## 2. Puntos comprometidos contra terminados

| HU | Historia | Puntos | Estado |
|---|---|---|---|
| HU-30 | Gestión de suscripción del nutriólogo | 8 | **Terminada** |
| HU-29 | Panel del administrador | 5 | **Terminada** |
| HU-33 | Respaldo automático de la base de datos | 3 | **Terminada con límites**: falta la restauración desde Backblaze B2 con la llave privada real y el respaldo de las 03:00 en un servidor |
| HU-32 | Despliegue en la nube y distribución de la app móvil | 8 | **Parcial**: scripts, workflows, imágenes y configuración de producción listos y ensayados en local; **sin despliegue real, URL, APK ni push** |
| HU-31 | Pruebas de integración y usabilidad con la clínica piloto | 5 | **Parcial**: E2E, carga, seguridad y accesibilidad hechas y con 4 defectos corregidos; **sin sesiones de usabilidad con participantes** |
| HU-34 | Documentación técnica y manual de usuario | 3 | **Parcial**: documentación del Sprint y de operación; **faltan los tres manuales de usuario** y la documentación técnica general |
| | **Comprometidos** | **32** | **16 terminados** (HU-30, HU-29 y HU-33) y **16 parciales** (HU-32, HU-31 y HU-34) |

**Qué decide el Product Owner.** Cuántos de los 16 puntos parciales se aceptan como terminados es una decisión del Product Owner: `[COMPLETAR]`. Las dos lecturas posibles se muestran en la velocidad.

**Por qué las parciales no se cerraron.** Dependen de cosas que no son código: un servidor y un dominio (HU-32), personas que prueben el sistema (HU-31) y los manuales que el equipo revisará con el producto final (HU-34). Todo lo que sí depende del código quedó hecho, probado y fusionado.

## 3. Velocidad

| Sprint | Puntos comprometidos | Puntos terminados | Historias |
|---|---|---|---|
| Sprint 1 | 42 | 42 | HU-05 a HU-13 (9) |
| Sprint 2 | 42 + 5 agregados = 47 | 47 | HU-14 a HU-22 (9) |
| Sprint 3 | 32 | 32 | HU-23 a HU-28 (6) |
| Sprint 4 | 32 | **16** completos (+16 parciales) | HU-29 a HU-34 (6) |

| Lectura | Puntos terminados (4 Sprints) | Velocidad promedio |
|---|---|---|
| Solo lo completo del Sprint 4 (16) | 42 + 47 + 32 + 16 = **137** | **34.25** puntos por Sprint |
| Si el Product Owner acepta las 3 parciales (32) | 42 + 47 + 32 + 32 = **153** | **38.25** puntos por Sprint |

El Sprint 4 quedó por debajo de los anteriores en puntos completos no por falta de esfuerzo sino porque la mitad de su alcance dependía de un servidor, de participantes y de la revisión del equipo. **Se trabajó más de lo que los puntos muestran:** además de las seis historias hubo cuatro defectos encontrados por las pruebas y corregidos con su PR (deadlock del login, pruebas dependientes de la fecha, foco de los modales y contraste), y el endurecimiento de producción (4C), que el plan trata como parte de HU-32.

## 4. Qué salió bien

- **Las pruebas encontraron defectos reales, no teóricos.** La carga reveló un **deadlock** y un agotamiento del pool de conexiones en el login simultáneo de una misma cuenta (un login solo tarda 25–40 ms; 10 a la vez esperaban 30 s). La suite pasada con la fecha real descubrió una **bomba de tiempo** en nuestras propias pruebas (reloj fijo en noviembre contra la hora real de la base) que dejó `develop` en rojo desde el 15/11. axe y la prueba de teclado encontraron que **los modales no manejaban el foco** y un **contraste** de 4.44:1 (AA exige 4.5:1). El simulacro de respaldos encontró un script que terminaba **con éxito dejando un archivo vacío**. Todos se corrigieron con una prueba de regresión.
- **Ensayar producción en local antes de pagar un servidor.** El mismo `docker-compose.prod.yml` con Caddy, perfil `prod`, CSP y cookie `Secure` se probó con Playwright y dejó al descubierto dos errores de documentación que habrían roto producción: `MAIL_REMITENTE` debe ser **solo la dirección** (nuestra guía decía `Nombre <dirección>` y rompía todo el correo) y el **catálogo de alimentos llega vacío** en producción (solo el perfil de desarrollo carga alimentos).
- **El administrador no ve datos clínicos por diseño.** `ArquitecturaAdminTest` (ArchUnit) impide que el módulo `admin` dependa de pacientes, consultas o planes: una regla de seguridad convertida en una prueba que falla si alguien la rompe.
- **Una regla en un solo lugar.** El modo de solo lectura es **un filtro** (`SuscripcionFiltro`): ningún endpoint de escritura nuevo puede olvidarlo, y una prueba recorre todas las rutas.
- **La concurrencia se protegió en la base de datos y se probó.** Dos pagos simultáneos crean periodos contiguos sin traslape (`EXCLUDE`), y dos altas simultáneas con 29 activos dan exactamente un 201 y un 409.
- **Calcular en vez de guardar.** La situación de la suscripción no se almacena: se calcula desde los periodos y la fecha del consultorio, con una caché que se invalida al terminar la transacción. No puede quedar desincronizada.
- **Seguridad de la cadena de suministro.** Un escaneo del historial de los cuatro repos con patrones (no había `gitleaks` instalado) no encontró secretos reales, Trivy en el CI (falla solo con altas y críticas **con arreglo**), `npm audit`, imágenes sin privilegios, base de datos sin puertos publicados y una prueba de que un `X-Forwarded-For` falso no evade el límite por IP.
- **Documentación ejecutable.** Los fragmentos de `codificacion.md` se extraen del código real con un script; los materiales imprimibles de usabilidad se generan desde sus Markdown.
- **Se mantuvo la regla de un PR por historia y de no fusionar con el CI en rojo**, y se aplicó a los defectos: cada uno tuvo su rama, su prueba y su PR.

## 5. Qué mejorar

- **Las pruebas con reloj fijo necesitan una ejecución programada.** Los checks del PR #30 estaban en verde y, al llegar la fecha, el CI de `develop` falló. Ninguna regla de «no fusionar en rojo» detecta esto. Conviene una corrida nocturna del CI y que las pruebas no mezclen un reloj simulado con `now()` de la base de datos.
- **La web no ejecuta sus pruebas en el CI** (solo lint, build y `npm audit`); 487 pruebas dependen de que alguien las corra a mano. Propuesto, sin decidir.
- **El workflow `e2e.yml` no se ha ejecutado en GitHub:** los repos del backend y de la web son privados y falta el *secret* `REPOS_TOKEN`. Mientras falte, el job avisa y no corre la suite.
- **Una ráfaga de más de ~15 sesiones simultáneas de la misma cuenta** puede agotar el pool de conexiones (cada petición puede necesitar dos: la bitácora usa otra transacción). No es el uso real, pero es un riesgo documentado; la mitigación estructural es un bloqueo en memoria por cuenta antes de pedir conexión.
- **El catálogo de alimentos llega vacío en producción.** Cada consultorio debe importar o capturar sus alimentos; la demostración «NutriSalud» no puede armar un menú sin cargar alimentos. Es una decisión de producto (derechos del SMAE).
- **La documentación se contradijo con el sistema** (`MAIL_REMITENTE`). Hay que validar el formato de las variables al arrancar (`ProduccionProperties`) y probar cada guía ejecutándola.
- **La base de datos de desarrollo se desfasó de su `.env`** (se creó con otra contraseña): no se pudo usar para los simulacros y hubo que armar un stack aparte. Conviene un solo comando que la recree.
- **Un error mío con Git:** se colaron `node_modules` en un commit de una rama de infra (no llegó a `develop`; la rama correcta es `docs/HU-31-usabilidad-pruebas` y la anterior quedó sin fusionar). Hay que revisar `git status` antes de commitear al crear un `package.json`.
- **Cobertura de la web (79 %)** es la más baja; sin umbral mínimo.
- **El despliegue real, el APK, el push, las capturas del teléfono y la usabilidad con personas siguen pendientes** y dependen de decisiones y recursos del equipo.

## 6. Lecciones del proyecto completo (cuatro Sprints)

1. **Modelar los datos primero y hacer cumplir la multi-tenencia en la base** (`consultorio_id NOT NULL` y llaves foráneas compuestas) fue lo que permitió agregar roles (paciente y administrador) sin filtrar datos entre consultorios: los tres roles quedaron separados en las pruebas de todas las rutas.
2. **Calcular lo derivado en lugar de guardarlo** (edad, IMC, situación de la suscripción, vigencia de un plan) evitó una clase entera de inconsistencias.
3. **Las reglas de concurrencia van en la base de datos** (`EXCLUDE`, restricciones, bloqueos de fila) y se prueban con hilos reales; validarlas solo en el servicio no alcanza.
4. **Un PR por historia con CI obligatorio** hizo reproducible el trabajo; y las pruebas deben poder correrse **cualquier día**, no solo el día en que se escribieron.
5. **Probar lo que se opera:** un respaldo que no se ha restaurado no es un respaldo. El simulacro completo (borrar el volumen y restaurar) encontró un defecto que ninguna prueba unitaria habría visto.
6. **Medir antes de afirmar.** Los números de cobertura, carga (p95), vulnerabilidades y accesibilidad se obtuvieron ejecutando las herramientas, y lo que no se pudo medir se escribió como «no verificado».
7. **Un mismo entorno para probar y para producir** (Docker Compose con el perfil `prod` en local) permitió descubrir errores de configuración sin gastar en infraestructura.
8. **La documentación debe poder comprobarse:** fragmentos extraídos del código, instrucciones ejecutadas antes de publicarlas y estados honestos («cumplida», «con límites», «parcial»).

## 7. Trabajo futuro

| Tema | Detalle |
|---|---|
| Despliegue real | Servidor (Azure for Students u otro), dominio propio, correo con SPF y DKIM (Resend), primer despliegue de `v1.0.0` con el workflow `desplegar` y calificaciones de securityheaders.com y SSL Labs |
| Distribución de la app | Generar y probar el **APK** con `eas build`; push real en **Android** (Firebase y un teléfono) y en **iOS** (Apple Developer, de pago); **publicación en las tiendas** |
| Pago en línea | Hoy los pagos los registra a mano el administrador |
| Facturación (**CFDI**) | Fuera de alcance de esta versión |
| **Derechos del SMAE** | Resolver con la editorial la carga de un catálogo base en producción; hoy llega vacío |
| Usabilidad | Sesiones con participantes (protocolo y herramientas listos), correcciones de severidad 3 y 4 y, después, una prueba con una clínica real |
| Operación | Restauración mensual desde B2 con la llave privada real, monitoreo con *dead man's switch*, recuperación a un punto en el tiempo (PITR) y replicación |
| Calidad | Pruebas de la web en el CI, corrida nocturna, OWASP dependency-check (necesita una clave de NVD), `REPOS_TOKEN` para el E2E en GitHub, pruebas de accesibilidad con lector de pantalla y automatizar la app móvil de punta a punta |
| Rendimiento | Bloqueo por cuenta en memoria antes de pedir conexión (ráfagas de la misma cuenta) |

## 8. Acuerdos del Sprint 3 y cómo quedaron

| Acuerdo del Sprint 3 | Estado |
|---|---|
| Conseguir un teléfono Android o emulador y un proyecto de Firebase para probar el push real | **Sin avance** (nadie tiene Android) |
| Decidir si se contrata Apple Developer para el push en iPhone | **Sin decidir** `[COMPLETAR]` |
| Tomar las capturas del móvil con un dispositivo de pruebas y completar las comparaciones | **Pendiente**: las pasa el equipo al final del Sprint |
| Correr la suite completa de cada repo al menos tres veces antes de cerrar una sección | **Cumplido en parte**: el E2E en 3 corridas seguidas y el backend tres veces en la sección 4B; el resto se corrió al menos una vez antes de cada PR |
| Configurar la cobertura de la web | **Cumplido** (web #22: 79.1 % de sentencias) |
| Leer `X-Forwarded-For` en el límite por IP | **Cumplido** (4C: proxy de confianza, con prueba de que un valor falso no engaña al límite) |
| Unificar `PacienteActual` y `CuentaPacienteService.obtenerActivo` | **Cumplido** (backend #26) |
| Derechos del SMAE | **Sin avance** |

## 9. Propuestas para después de este Sprint

Lo que quedó a cargo de otras personas (sesiones de usabilidad, capturas del iPhone, despliegue, APK, push, firmas y decisiones) está en una sola tabla, con lo que cada punto necesita, en la sección «Pendiente a cargo del equipo» del [`README.md`](README.md).

| Acuerdo | Responsable | Fecha |
|---|---|---|
| Conducir las sesiones de usabilidad (≥ 3 nutriólogas y ≥ 3 pacientes) y pasar las hojas | `[COMPLETAR]` | `[COMPLETAR]` |
| Decidir si se despliega la versión 1.0.0 en la nube y con qué dominio | `[COMPLETAR]` | `[COMPLETAR]` |
| Crear el *secret* `REPOS_TOKEN` para correr el E2E en GitHub y decidir si las pruebas de la web entran al CI | `[COMPLETAR]` | `[COMPLETAR]` |
| Decidir qué catálogo de alimentos se carga en producción | `[COMPLETAR]` | `[COMPLETAR]` |
| Aceptar o no los puntos parciales (HU-32, HU-31 y HU-34) | Product Owner `[COMPLETAR]` | `[COMPLETAR]` |

## 10. Opiniones del equipo

| Persona | Qué funcionó | Qué cambiaría |
|---|---|---|
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |

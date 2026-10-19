# Retrospectiva del Sprint 3

> Documento base para el Capítulo IV (Iteración 3). Los datos que solo conoce el equipo (fechas reales de la ceremonia y opiniones) están marcados con `[COMPLETAR]`.

## 1. Datos del Sprint

| Dato | Valor |
|---|---|
| Objetivo | Que el paciente use NutriSaaS desde el teléfono: activar su cuenta con un código, ver su inicio y su plan, registrar su peso, ver su progreso y recibir avisos |
| Periodo del Sprint | `[COMPLETAR]` (el código se desarrolló entre el 18 y el 19 de octubre de 2026) |
| Planning / Review / Retrospectiva | `[COMPLETAR]` |
| Equipo | 3 personas + Claude Code `[COMPLETAR roles y asistencia]` |

## 2. Puntos comprometidos contra terminados

| HU | Historia | Puntos | Estado |
|---|---|---|---|
| HU-23 | Invitar paciente a la aplicación móvil | 3 | Terminada |
| HU-24 | Inicio de sesión y pantalla principal en la aplicación móvil | 8 | Terminada |
| HU-25 | Consultar plan nutricional asignado en la aplicación móvil | 5 | Terminada |
| HU-26 | Registrar peso y medidas desde la aplicación móvil | 3 | Terminada |
| HU-27 | Visualizar gráficas de progreso en la aplicación móvil | 5 | Terminada |
| HU-28 | Notificaciones push al paciente | 8 | Terminada **con una excepción**: la entrega del push en un teléfono real no se pudo verificar |
| | **Comprometidos** | **32** | **32 terminados** |

**Sobre HU-28.** Los criterios que dependen de nuestro código (bandeja, disparadores, envío después del commit, registro del dispositivo, formato de la API de Expo) están probados. La recepción de la notificación en un teléfono depende de cuentas externas que el equipo no tenía en el Sprint (un proyecto de Firebase con un teléfono Android o emulador, o una cuenta de Apple Developer de pago para iPhone). Se contó como terminada porque el código y la guía están listos; `[COMPLETAR: confirmar con el Product Owner si acepta esta forma de cerrarla o prefiere dejar HU-28 abierta hasta la prueba real]`.

## 3. Velocidad

| Sprint | Puntos comprometidos | Puntos terminados | Historias |
|---|---|---|---|
| Sprint 1 | 42 | 42 | HU-05 a HU-13 (9) |
| Sprint 2 | 42 + 5 agregados = 47 | 47 | HU-14 a HU-22 (9) |
| Sprint 3 | 32 | 32 | HU-23 a HU-28 (6) |

El Sprint 3 se planeó con menos puntos (32) que la velocidad de referencia (42 a 47) porque incluía la app móvil nueva y los pendientes técnicos del Sprint 2; esa diferencia de **10 a 15 puntos** se usó en esos pendientes (disparador de aislamiento, caché de Maven en Docker, plantilla de PR) y en dos cosas no planeadas: el recorrido de extremo a extremo y la corrección de una prueba inestable. Velocidad media de los tres Sprints: **40.3 puntos**. `[COMPLETAR: capacidad real del equipo para el Sprint 4]`.

## 4. Qué salió bien

- **Se cumplió el acuerdo de abrir un PR por historia.** Las seis historias y los tres pendientes técnicos entraron a `develop` por pull request, cada uno con sus pruebas y capturas en la descripción. En el Sprint 2 no se había abierto ninguno.
- **Compartir en vez de copiar.** La lógica de tokens de renovación del Sprint 1 se extrajo a `SesionService` y `CredencialesService` sin tocar el comportamiento de la web: las pruebas de autenticación existentes pasaron sin modificarlas, y el móvil reutiliza rotación, familia y detección de reutilización.
- **Seguridad por rol demostrada en ambos sentidos.** Una prueba recorre todas las rutas registradas y se comprobó en vivo: 11 rutas del paciente (401 sin token, 403 con token de nutriólogo) y 56 del personal (403 con token de paciente, 401 sin token), 0 fallas. El paciente se toma solo del JWT.
- **El push nunca puede romper una operación.** El envío ocurre después del commit y en un hilo propio, detrás de un puerto (`NotificadorPush`): con *rollback* no se envía nada y un Expo caído o lento no afecta ni al plan ni a la bandeja. Las pruebas con WireMock cubren éxito, `DeviceNotRegistered`, lotes, tiempo agotado, 503 y respuesta malformada.
- **Las pruebas con reloj fijo.** `Clock` fijo en el backend y fechas fijas en el móvil hicieron reproducibles los valores de Ana (−5.1 kg, el recordatorio del 08/03 contra el 15/03).
- **Las pruebas encontraron errores reales.** Una carrera en la tarea semanal (`FOR UPDATE SKIP LOCKED` no basta: la selección usa una foto anterior de la base, por lo que se vuelve a verificar con el paciente bloqueado) y un cliente HTTP que agotaba el tiempo por la negociación HTTP/2 con Expo (ahora fuerza HTTP/1.1).
- **El recorrido de extremo a extremo** (`flujo-sprint3-e2e.mjs`) conecta la web, Mailpit, la API y la sesión del paciente en nueve pasos y quedó como evidencia repetible.

## 5. Qué mejorar

- **El push real no se verificó.** Faltan una cuenta de Firebase con teléfono o emulador Android y una cuenta de Apple Developer para iPhone (la demostración se hizo con iPhone y Expo Go). Expo Go ya no recibe push remoto en Android desde el SDK 53, así que haría falta una *development build*.
- **No hubo emulador ni Maestro:** la parte móvil del recorrido se hace con las mismas peticiones HTTP que la app, y la interfaz solo se verificó con pruebas de componentes y a mano. Falta automatizarla de punta a punta.
- **Las capturas del teléfono se hicieron a mano y quedaron pendientes.** Hace falta una forma repetible de tomarlas (emulador o dispositivo de pruebas).
- **La IP de desarrollo cambia con la red.** La app apunta a la IP de la computadora y deja de conectarse al cambiar de red Wi-Fi («No pudimos conectar con el servidor»). Ocurrió al menos dos veces; conviene un nombre estable o un túnel para las demostraciones.
- **Una prueba móvil era inestable** (el servidor falso respondía a la ruta de progreso con los datos del inicio): fallaba 2 de 3 corridas y se encontró hasta la verificación final. Corregida en el PR móvil [#15](https://github.com/CarlosDiazzz/nutrisaas-mobile/pull/15). Conviene correr la suite completa varias veces antes de cerrar una sección.
- **Un PR se fusionó sobre la rama equivocada** (móvil #12 sobre la de HU-25) y hubo que abrir el #13 para llevar el contenido a `develop`.
- **La web no mide cobertura** (no hay proveedor de cobertura de Vitest configurado).
- **La migración V3_1** (tipo y referencia en `notificaciones`) se agregó sin esperar el visto bueno que pedía el contexto, porque se pidió continuar sin pausas. Es aditiva y reversible mientras no esté en producción. `[COMPLETAR: ¿el equipo la aprueba?]`
- **Un reinicio inexplicado de los contenedores** durante la verificación final (sin errores de memoria ni reinicios por fallo); no se encontró la causa.
- **Una regla poco visible:** si la nutrióloga registra una consulta y la paciente su peso el mismo día, el resumen muestra el de la consulta (la serie conserva ambos). Conviene mostrarlo en la interfaz.

## 6. Deuda técnica registrada

| Tema | Detalle |
|---|---|
| Push en iOS | Requiere Apple Developer (de pago); fuera del Sprint 3 |
| Prueba real de push en Android | Proyecto de Firebase, `google-services.json`, cuenta de servicio FCM V1 en EAS, `eas init` y una *development build* (guía en `docs/movil.md`) |
| `PacienteActual` y `CuentaPacienteService.obtenerActivo` | Hacen casi lo mismo; unificarlos |
| Límite de activaciones por IP | Usa `getRemoteAddr()`; detrás de un proxy hay que leer `X-Forwarded-For` (Sprint 4) |
| Capturas del móvil | Inicio, Mi plan, Progreso, Registrar, Avisos y Perfil, y su comparación con el diseño |
| PR retroactivos del Sprint 2 | Las ramas del Sprint 2 se fusionaron sin PR |
| Cobertura de la web | Configurar el proveedor de Vitest |
| Derechos del SMAE | Heredada del Sprint 2: el catálogo oficial sigue sin cargarse |

## 7. Acuerdos para el Sprint 4

Acuerdos del Sprint 2 y cómo quedaron:

| Acuerdo del Sprint 2 | Estado |
|---|---|
| Abrir PR por historia hacia `develop` | **Cumplido** |
| Informar cifras con `./mvnw clean verify` | **Cumplido** |
| Cachear Maven en el `Dockerfile` | **Cumplido** (backend #12) |
| Decidir el disparador de aislamiento de `menu_alimentos` | **Cumplido** (V2_3, backend #11) |
| Resolver con la editorial los derechos del SMAE | Sin avance `[COMPLETAR]` |

Propuestas nuevas:

| Acuerdo | Responsable | Fecha |
|---|---|---|
| Conseguir un teléfono Android o emulador y un proyecto de Firebase para probar el push real | `[COMPLETAR]` | `[COMPLETAR]` |
| Decidir si se contrata Apple Developer para el push en iPhone | `[COMPLETAR]` | `[COMPLETAR]` |
| Tomar las capturas del móvil con un dispositivo o emulador de pruebas y completar las comparaciones | `[COMPLETAR]` | `[COMPLETAR]` |
| Correr la suite completa de cada repo al menos tres veces antes de cerrar una sección | `[COMPLETAR]` | `[COMPLETAR]` |
| Configurar la cobertura de la web y leer `X-Forwarded-For` en el límite por IP | `[COMPLETAR]` | `[COMPLETAR]` |

## 8. Opiniones del equipo

| Persona | Qué funcionó | Qué cambiaría |
|---|---|---|
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |
| `[COMPLETAR]` | `[COMPLETAR]` | `[COMPLETAR]` |

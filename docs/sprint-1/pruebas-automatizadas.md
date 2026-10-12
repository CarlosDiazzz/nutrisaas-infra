# Sprint 1 — Pruebas automatizadas

Backend: **146 métodos de prueba** (174 ejecuciones con las parametrizadas) con `./mvnw verify`. Web: **86 casos** (95 ejecuciones con `it.each`) con `npm run test`. Las descripciones del backend salen de los nombres de los métodos.

## Backend

| Clase | Tipo | Qué verifica |
|---|---|---|
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería agendar una cita con el nombre del paciente y su estado inicial. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 con el paciente con quien se empalma y su horario. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería permitir citas contiguas que solo se tocan en el borde. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Dos nutriologos del mismo consultorio pueden tener citas a la misma hora. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 si el nutriologo es de otro consultorio. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Una cita cancelada libera el horario. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 cuando la cita termina antes de empezar o dura mas de 8 horas. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 al agendar a un paciente dado de baja. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 si faltan los campos obligatorios. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería seguir las transiciones de estado y rechazar las demas con conflicto. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería permitir pedir atendida por la api. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería reprogramar cambiando solo el horario y reiniciando el recordatorio. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 al reprogramar sobre otra cita o una cita terminada. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería listar solo las citas del rango del nutriologo autenticado por orden. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería listar las citas de un paciente de todos los nutriologos. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería incluir una cita que empieza antes del rango pero termina dentro. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 con un rango invalido o mayor a93 dias. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería ver ni modificar las citas de otro consultorio. |
| AgendaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | La restriccion de la base cubre las peticiones simultaneas. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería crear la consulta y dejar la cita atendida. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería atender una cita confirmada. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería crear una segunda consulta de la misma cita. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería crear nada si la cita esta cancelada. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 si la cita es de otro paciente y no cambiar nada. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 si la cita es de otro consultorio. |
| ConsultaDesdeCitaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Una consulta sin cita no toca la agenda. |
| EstadoCitaTest | Unitaria | Debería permitir las transiciones de la tabla. _(parametrizada)_ |
| EstadoCitaTest | Unitaria | Debería rechazar cualquier otra transicion con conflicto. _(parametrizada)_ |
| EstadoCitaTest | Unitaria | Debería reprogramar solo inicio y fin y reiniciar el recordatorio. |
| EstadoCitaTest | Unitaria | No debería reprogramar una cita terminada. _(parametrizada)_ |
| PlantillaRecordatorioTest | Unitaria | Debería mostrar fecha y hora en la zona del consultorio en espanol. |
| PlantillaRecordatorioTest | Unitaria | Debería elegir el asunto segun el dia de la cita. |
| PlantillaRecordatorioTest | Unitaria | Debería usar el dia local y no el de utc para decidir si es de manana o hoy. |
| PlantillaRecordatorioTest | Unitaria | Debería omitir el lugar y el telefono cuando el consultorio no los tiene. |
| PlantillaRecordatorioTest | Unitaria | Debería escapar el html de los datos que escribe el usuario. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería enviar el recordatorio de una cita proxima y marcarlo en la misma transaccion. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería incluir el segundo apellido del nutriologo en el correo. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería enviar el mismo recordatorio dos veces. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería enviar un solo correo aunque la tarea corra dos veces al mismo tiempo. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería enviar si el paciente no tiene correo o la cita esta fuera de la ventana. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería enviar si la cita esta cancelada atendida o el paciente esta de baja. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería enviar de nuevo una cita reprogramada. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería reintentar en la siguiente ejecucion si el servidor de correo falla. |
| RecordatorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | La api indica que el recordatorio ya se envio. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar consultorio usuario y nutriologo en una transaccion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería entregar la cookie de renovacion http only con same site strict y ruta de auth. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería guardar solo el hash del token de renovacion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 cuando el correo ya tiene cuenta. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 con detalle cuando la contrasena tiene menos de 10 caracteres. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 401 con mensaje generico cuando la contrasena es incorrecta. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder igual cuando el correo no existe. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería bloquear la cuenta al sexto intento aunque la contrasena sea correcta. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería rotar el token de renovacion en cada renovacion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería revocar toda la familia cuando se reutiliza un token de renovacion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 401 cuando no hay cookie de renovacion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería revocar la sesion y borrar la cookie al cerrar sesion. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 401 en rutas protegidas sin token. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 401 cuando el token de acceso es invalido. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería devolver el usuario y su consultorio en yo. |
| AuthIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar el login exitoso y el fallido en la bitacora sin datos personales. |
| JwtServiceTest | Unitaria | Debería recuperar los claims del usuario de un token valido. |
| JwtServiceTest | Unitaria | Debería rechazar un token expirado. |
| JwtServiceTest | Unitaria | Debería aceptar un token justo antes de expirar. |
| JwtServiceTest | Unitaria | Debería rechazar un token firmado con otro secreto. |
| JwtServiceTest | Unitaria | Debería rechazar un token manipulado. |
| JwtServiceTest | Unitaria | Debería rechazar texto que no es un token. |
| JwtServiceTest | Unitaria | Debería permitir usuarios sin consultorio. |
| JwtServiceTest | Unitaria | Debería negarse a arrancar con un secreto corto. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar la consulta con su medicion y calcular el imc. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería almacenar el imc en la base de datos. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería listar el historial de la mas reciente a la mas antigua. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando faltan el peso o la talla. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando las medidas estan fuera de rango. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 cuando el paciente esta dado de baja. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería conservar el historial de un paciente dado de baja. |
| ConsultaIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar la consulta en la bitacora. |
| ImcTest | Unitaria | Debería calcular el imc con un decimal. |
| ImcTest | Unitaria | Debería clasificar segun los limites de la oms. _(parametrizada)_ |
| ImcTest | Unitaria | Debería clasificar con el valor redondeado que ve el nutriologo. |
| ImcTest | Unitaria | Debería calcular bajo peso y obesidad severa con medidas reales. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería actualizar los datos del consultorio. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando el telefono o la zona horaria son invalidos. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería modificar el consultorio de otro aunque se pida por id. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería reemplazar la lista completa de horarios. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 cuando dos bloques del mismo dia se traslapan. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería permitir bloques contiguos y del mismo horario en dias distintos. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 cuando la hora de fin no es posterior a la de inicio. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando el dia de la semana no esta entre 1 y7. |
| ConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería afectar los horarios de otro consultorio. |
| MigracionesIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Flyway debería aplicar la migracion v1 sin errores. |
| MigracionesIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería tener las extensiones btree gist y pg trgm. |
| MigracionesIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Citas sin empalme debería rechazar citas empalmadas del mismo nutriologo. |
| InicioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería resumir el dia con indicadores y citas del nutriologo. |
| InicioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería contar ni mostrar datos de otro consultorio. |
| InicioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 401 sin sesion. |
| NutriologoIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería actualizar el perfil profesional del usuario. |
| NutriologoIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 cuando la cedula ya pertenece a otro nutriologo. |
| NutriologoIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando la cedula no tiene entre 7 y8 digitos. |
| NutriologoIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería listar solo los nutriologos del propio consultorio. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al consultar un paciente de otro consultorio. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al editar un paciente de otro consultorio y no cambiar sus datos. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al dar de baja un paciente de otro consultorio y mantenerlo activo. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al ver el expediente de un paciente de otro consultorio. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al ver las alergias de un paciente de otro consultorio. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 404 al registrar o ver consultas de un paciente de otro consultorio. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería mostrar al paciente de b en el listado ni en las busquedas de a. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar cada intento como acceso denegado en la bitacora de a. |
| AislamientoPorConsultorioIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería permitir indicar el consultorio por la peticion. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería listar el catalogo de niveles de actividad ordenado. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería devolver un expediente vacio al crear el paciente. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería actualizar el expediente y devolver la descripcion del nivel. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 422 cuando el nivel de actividad no existe. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar la consulta del expediente en la bitacora. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería agregar listar y quitar alergias. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 409 al repetir una sustancia sin distinguir mayusculas. |
| ExpedienteYAlergiasIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando el tipo de alergia no es valido. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería crear paciente con expediente vacio y consentimiento en una transaccion. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 si no se confirma el consentimiento. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando el telefono no tiene 10 digitos. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando faltan los campos obligatorios. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería calcular la edad con la fecha de nacimiento. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería editar los datos del paciente. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería dar de baja sin borrar el registro. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería buscar por nombre o apellidos sin distinguir mayusculas. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería tratar los comodines de like como comodines. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería paginar ordenando por apellido. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería responder 400 cuando el tamano de pagina es invalido. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería mostrar la fecha de la ultima consulta en el listado. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | Debería registrar la alta la edicion y la baja en la bitacora solo con ids. |
| PacienteIntegrationTest | Integración (Spring + PostgreSQL con Testcontainers) | No debería permitir el listado sin sesion. |
| PacienteTest | Unitaria | Debería cumplir anios el dia del cumpleanios. |
| PacienteTest | Unitaria | Debería calcular la edad de quien nacio un 29 de febrero. |
| PacienteTest | Unitaria | Debería armar el nombre completo con y sin segundo apellido. |
| PacienteTest | Unitaria | Debería conservar la primera fecha de baja si se repite la baja. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 400 con detalle de campos cuando la validacion falla. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 404 cuando el recurso no existe. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 422 cuando se viola una regla de negocio. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 403 cuando se deniega el acceso. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 403 cuando spring security deniega el acceso. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 500 sin filtrar la traza cuando ocurre un error inesperado. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 409 cuando el valor esta duplicado. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 409 cuando el horario se empalma. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 409 cuando la llave foranea no se cumple. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 400 cuando se viola una restriccion check. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | No debería registrar en el log los valores del renglon que viola la restriccion. |
| GlobalExceptionHandlerTest | Controlador (@WebMvcTest) | Debería responder 500 cuando el sql state de integridad no esta mapeado. |

## Web (Vitest + Testing Library)

| Archivo | Grupo | Qué verifica |
|---|---|---|
| `src/api/httpClient.test.js` | httpClient | envía el token de acceso en el encabezado Authorization |
| `src/api/httpClient.test.js` | httpClient | renueva la sesión y repite la petición cuando el token expiró |
| `src/api/httpClient.test.js` | httpClient | comparte una sola renovación entre peticiones simultáneas |
| `src/api/httpClient.test.js` | httpClient | cierra la sesión cuando la renovación falla |
| `src/api/httpClient.test.js` | httpClient | no intenta renovar cuando falla el inicio de sesión |
| `src/api/httpClient.test.js` | httpClient | normaliza el ProblemDetail del servidor, incluidos los errores por campo |
| `src/api/httpClient.test.js` | httpClient | renovarSesion devuelve la sesión y avisa al manejador |
| `src/features/agenda/components/AgendarCitaModal.test.jsx` | AgendarCitaModal | muestra el día de la franja elegida y sus horas en la zona del consultorio |
| `src/features/agenda/components/AgendarCitaModal.test.jsx` | AgendarCitaModal | pide elegir un paciente antes de agendar |
| `src/features/agenda/components/AgendarCitaModal.test.jsx` | AgendarCitaModal | busca al paciente por nombre y envía los horarios convertidos a UTC |
| `src/features/agenda/components/AgendarCitaModal.test.jsx` | AgendarCitaModal | rechaza una hora de fin que no es posterior a la de inicio |
| `src/features/agenda/components/AgendarCitaModal.test.jsx` | AgendarCitaModal | muestra dentro del modal el error del servidor (empalme) |
| `src/features/agenda/components/DetalleCitaModal.test.jsx` | DetalleCitaModal | muestra el paciente, el nutriólogo, el motivo, el estado y el horario en la zona del consultorio |
| `src/features/agenda/components/DetalleCitaModal.test.jsx` | DetalleCitaModal | en una cita confirmada ofrece iniciar, reprogramar, no asistió y cancelar (sin confirmar) |
| `src/features/agenda/components/DetalleCitaModal.test.jsx` | DetalleCitaModal | en una cita programada también ofrece confirmar |
| `src/features/agenda/components/DetalleCitaModal.test.jsx` | DetalleCitaModal | avisa cada acción elegida |
| `src/features/agenda/components/DetalleCitaModal.test.jsx` | DetalleCitaModal | se cierra con Escape |
| `src/features/agenda/utils/eventos.test.js` | citaAEvento | convierte la cita en un evento con su nombre, horario y clase de color |
| `src/features/agenda/utils/eventos.test.js` | citaAEvento | solo permite arrastrar las citas pendientes |
| `src/features/agenda/utils/eventos.test.js` | citaAEvento | usa una clase distinta para cada estado |
| `src/features/agenda/utils/eventos.test.js` | finPorDefecto | termina 45 minutos después del inicio |
| `src/features/agenda/utils/eventos.test.js` | diasOcultos | oculta sábado y domingo cuando no hay horario de atención en fin de semana |
| `src/features/agenda/utils/eventos.test.js` | diasOcultos | muestra el sábado o el domingo si el consultorio atiende ese día |
| `src/features/auth/pages/paginasDeAuth.test.jsx` | LoginPage | muestra el mensaje genérico del servidor cuando las credenciales son incorrectas |
| `src/features/auth/pages/paginasDeAuth.test.jsx` | LoginPage | no llama al servidor si el formulario está vacío |
| `src/features/auth/pages/paginasDeAuth.test.jsx` | RegistroPage | muestra bajo el campo de correo que ya existe una cuenta cuando el servidor responde 409 |
| `src/features/auth/pages/paginasDeAuth.test.jsx` | RegistroPage | pide al menos 10 caracteres de contraseña antes de llamar al servidor |
| `src/features/auth/pages/paginasDeAuth.test.jsx` | RegistroPage | envía los datos del formulario con el segundo apellido vacío |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | consultorioSchema | acepta el teléfono con espacios y lo normaliza a 10 dígitos |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | consultorioSchema | acepta teléfono y cédula vacíos |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | consultorioSchema | rechaza un teléfono que no tiene 10 dígitos |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | consultorioSchema | rechaza una cédula de 6 dígitos y acepta una de 7 u 8 |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | bloqueSchema | exige que la hora de fin sea posterior a la de inicio |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | bloqueSchema | convierte el día a número |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | teléfono | formatea 10 dígitos en grupos de 3-3-4 |
| `src/features/consultorio/schemas/consultorioSchema.test.js` | teléfono | limpia espacios y guiones |
| `src/features/inicio/pages/InicioPage.test.jsx` | InicioPage | saluda por el nombre y muestra los cuatro indicadores |
| `src/features/inicio/pages/InicioPage.test.jsx` | InicioPage | lista las citas del día con hora local, estado y enlace al expediente |
| `src/features/inicio/pages/InicioPage.test.jsx` | InicioPage | muestra un texto cuando no hay citas hoy |
| `src/features/pacientes/components/NuevaConsultaModal.test.jsx` | NuevaConsultaModal | calcula el IMC en vivo y muestra su clasificación |
| `src/features/pacientes/components/NuevaConsultaModal.test.jsx` | NuevaConsultaModal | el campo del IMC es de solo lectura (un <output>) |
| `src/features/pacientes/components/NuevaConsultaModal.test.jsx` | NuevaConsultaModal | exige peso y talla antes de guardar |
| `src/features/pacientes/components/NuevaConsultaModal.test.jsx` | NuevaConsultaModal | envía números, nulos para los opcionales vacíos y la cita de origen |
| `src/features/pacientes/components/NuevaConsultaModal.test.jsx` | NuevaConsultaModal | rechaza una talla fuera de rango |
| `src/features/pacientes/pages/PacientesPage.test.jsx` | PacientesPage | muestra los pacientes con edad, teléfono con formato y fecha de la última consulta |
| `src/features/pacientes/pages/PacientesPage.test.jsx` | PacientesPage | busca con retraso y reinicia a la primera página |
| `src/features/pacientes/pages/PacientesPage.test.jsx` | PacientesPage | cambia al listado de dados de baja |
| `src/features/pacientes/pages/PacientesPage.test.jsx` | PacientesPage | pide confirmación antes de dar de baja y no usa la baja hasta confirmar |
| `src/features/pacientes/pages/PacientesPage.test.jsx` | PacientesPage | muestra el texto de vacío cuando no hay resultados |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteCreacionSchema | acepta un paciente válido y normaliza el teléfono |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteCreacionSchema | exige el consentimiento |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteCreacionSchema | rechaza un teléfono de menos de 10 dígitos con el mensaje del diseño |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteCreacionSchema | acepta teléfono y correo vacíos |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteCreacionSchema | rechaza una fecha de nacimiento futura y un sexo inválido |
| `src/features/pacientes/schemas/pacienteSchema.test.js` | pacienteEdicionSchema | no pide el consentimiento |
| `src/features/pacientes/utils/imc.test.js` | calcularImc | calcula el IMC con un decimal y lo clasifica |
| `src/features/pacientes/utils/imc.test.js` | calcularImc | respeta los límites de la OMS con el valor ya redondeado |
| `src/features/pacientes/utils/imc.test.js` | calcularImc | devuelve null cuando falta el peso o la talla, o no son válidos |
| `src/routes/ProtectedRoute.test.jsx` | ProtectedRoute | muestra un indicador mientras intenta recuperar la sesión |
| `src/routes/ProtectedRoute.test.jsx` | ProtectedRoute | muestra el contenido cuando la cookie de renovación recupera la sesión |
| `src/routes/ProtectedRoute.test.jsx` | ProtectedRoute | envía a /login cuando no hay sesión que recuperar |
| `src/shared/components/ui/Paginacion.test.jsx` | paginasVisibles | muestra todas las páginas cuando son pocas |
| `src/shared/components/ui/Paginacion.test.jsx` | paginasVisibles | resume con puntos suspensivos las páginas lejanas a la actual |
| `src/shared/components/ui/Paginacion.test.jsx` | Paginacion | muestra el rango de elementos y el total |
| `src/shared/components/ui/Paginacion.test.jsx` | Paginacion | muestra 0–0 cuando no hay elementos |
| `src/shared/components/ui/Paginacion.test.jsx` | Paginacion | avisa la página elegida y deshabilita "anterior" en la primera |
| `src/shared/components/ui/componentes.test.jsx` | Input | asocia la etiqueta, el error y la ayuda con el campo |
| `src/shared/components/ui/componentes.test.jsx` | Input | muestra la ayuda solo cuando no hay error |
| `src/shared/components/ui/componentes.test.jsx` | Input | marca el campo como solo lectura |
| `src/shared/components/ui/componentes.test.jsx` | Button | no dispara el clic mientras está cargando |
| `src/shared/components/ui/componentes.test.jsx` | Alert | usa role alert para errores y status para éxito |
| `src/shared/components/ui/componentes.test.jsx` | Avatar | calcula máximo dos iniciales en mayúsculas |
| `src/shared/components/ui/componentes.test.jsx` | Table | muestra el texto de vacío cuando no hay filas |
| `src/shared/components/ui/componentes.test.jsx` | Table | muestra un esqueleto mientras carga |
| `src/shared/components/ui/componentes.test.jsx` | Table | renderiza una fila por elemento |
| `src/shared/components/ui/componentes.test.jsx` | Modal | se cierra con Escape y expone el título como nombre del diálogo |
| `src/shared/hooks/useDebounce.test.js` | useDebounce | entrega el valor nuevo solo después del retraso |
| `src/shared/hooks/useDebounce.test.js` | useDebounce | reinicia el conteo si el valor vuelve a cambiar |
| `src/shared/utils/fechas.test.js` | fechas en la zona del consultorio | muestra la fecha larga en español |
| `src/shared/utils/fechas.test.js` | fechas en la zona del consultorio | muestra la fecha corta y la hora de 24 horas |
| `src/shared/utils/fechas.test.js` | fechas en la zona del consultorio | usa el día local y no el de UTC cuando difieren |
| `src/shared/utils/fechas.test.js` | fechas en la zona del consultorio | respeta otra zona horaria |
| `src/shared/utils/fechas.test.js` | fechas en la zona del consultorio | elige el saludo según la hora local |
| `src/shared/utils/fechas.test.js` | aInstanteUtc | convierte la hora local del consultorio al instante UTC |
| `src/shared/utils/fechas.test.js` | aInstanteUtc | es la operación inversa de formatearHora |
| `src/shared/utils/fechas.test.js` | aInstanteUtc | respeta el horario de verano de otras zonas |

## Recorrido de extremo a extremo

`nutrisaas-web/scripts/flujo-e2e.mjs` (Playwright) recorre el flujo completo contra el stack real: registro → recarga de sesión → consultorio → paciente → aislamiento entre consultorios → antecedentes → consulta → agenda → arrastrar cita → consulta desde la cita → empalme → recordatorio en Mailpit (una sola vez) → inicio → edición y baja de paciente.

# Sprint 1 — Pruebas de aceptación

Ejecutadas el 11 de octubre de 2026 contra el stack completo (`docker compose -f docker-compose.yml -f docker-compose.local.yml up`) con `node scripts/flujo-e2e.mjs --base http://localhost:5173`. La evaluación es «Aprobada» solo si el paso se ejecutó y pasó; todas las verificaciones del recorrido terminaron sin errores.

## PA-05
- **Código:** PA-05
- **Historia:** HU-05 Registro de nutriólogo y alta de consultorio
- **Condiciones:** El stack está levantado y no existe una cuenta con el correo que se usará.
- **Pasos:**
  1. Abrir `/registro`.
  2. Capturar consultorio, nombre, primer apellido, correo y contraseña de 10 o más caracteres.
  3. Pulsar «Crear cuenta».
  4. Repetir el registro con el mismo correo (cuenta nueva desde la API).
- **Resultado esperado 1:** Se crean el consultorio, la cuenta con rol NUTRIOLOGO y el nutriólogo responsable; se abre el inicio con el nombre real en el menú.
- **Resultado esperado 2:** Una contraseña de menos de 10 caracteres se rechaza antes de llamar al servidor.
- **Resultado esperado 3:** Un correo ya registrado responde 409 y se muestra «Ya existe una cuenta con este correo.» bajo el campo.
- **Evidencia:** Pasos 1 a 3 en `flujo-e2e.mjs` («registro»); correo duplicado y contraseña corta con pruebas de integración (`AuthIntegrationTest`) y de la página (`paginasDeAuth.test.jsx`).
- **Evaluación:** Aprobada

## PA-06
- **Código:** PA-06
- **Historia:** HU-06 Inicio de sesión y control de acceso
- **Condiciones:** Existe la cuenta de PA-05.
- **Pasos:**
  1. Cerrar sesión y entrar con una contraseña incorrecta.
  2. Entrar con la contraseña correcta.
  3. Recargar la página.
  4. Con la cuenta de otro consultorio, pedir un paciente del primero.
- **Resultado esperado 1:** La contraseña incorrecta muestra «Correo o contraseña incorrectos.».
- **Resultado esperado 2:** La contraseña correcta abre el inicio; recargar conserva la sesión (cookie de renovación).
- **Resultado esperado 3:** Un paciente de otro consultorio responde 404.
- **Evidencia:** `flujo-e2e.mjs`: «login», «recargar la página recupera la sesión» y «aislamiento»; bloqueo al sexto intento y reutilización de token con `AuthIntegrationTest`.
- **Evaluación:** Aprobada

## PA-07
- **Código:** PA-07
- **Historia:** HU-07 Registrar paciente
- **Condiciones:** Sesión iniciada.
- **Pasos:**
  1. Pacientes → «Nuevo paciente».
  2. Capturar un teléfono de 5 dígitos y guardar.
  3. Corregir el teléfono y guardar sin marcar el consentimiento.
  4. Marcar el consentimiento y guardar.
- **Resultado esperado 1:** El teléfono de 5 dígitos muestra «Captura un teléfono de 10 dígitos.».
- **Resultado esperado 2:** Sin consentimiento no se guarda.
- **Resultado esperado 3:** El paciente se crea en el consultorio del nutriólogo con su expediente vacío y su consentimiento.
- **Evidencia:** `flujo-e2e.mjs`: «paciente: valida teléfono y consentimiento».
- **Evaluación:** Aprobada

## PA-08
- **Código:** PA-08
- **Historia:** HU-08 Consultar, editar y dar de baja pacientes
- **Condiciones:** Existen pacientes en el consultorio.
- **Pasos:**
  1. Buscar por apellido en el listado.
  2. Abrir un paciente, cambiar el teléfono en «Datos generales» y guardar.
  3. Pulsar «Dar de baja» y confirmar.
  4. Elegir «Dados de baja» en el filtro.
- **Resultado esperado 1:** La búsqueda devuelve solo pacientes del consultorio; sin coincidencias muestra «No se encontraron pacientes».
- **Resultado esperado 2:** La edición se refleja al guardar.
- **Resultado esperado 3:** El paciente sale de los activos y aparece en «Dados de baja»; su historial se conserva.
- **Evidencia:** `flujo-e2e.mjs`: «pacientes: la búsqueda filtra el listado» y «editar el teléfono y dar de baja».
- **Evaluación:** Aprobada

## PA-09
- **Código:** PA-09
- **Historia:** HU-09 Expediente clínico
- **Condiciones:** Existe un paciente.
- **Pasos:**
  1. Abrir la pestaña «Antecedentes».
  2. Capturar antecedentes, elegir nivel de actividad y objetivo, y guardar.
  3. Agregar una intolerancia (Lactosa).
- **Resultado esperado 1:** El expediente se guarda y el encabezado muestra el nivel de actividad.
- **Resultado esperado 2:** La intolerancia aparece en la tarjeta de alergias.
- **Resultado esperado 3:** Cada paciente tiene un solo expediente.
- **Evidencia:** `flujo-e2e.mjs`: «antecedentes».
- **Evaluación:** Aprobada

## PA-10
- **Código:** PA-10
- **Historia:** HU-10 Consulta y mediciones
- **Condiciones:** Existe un paciente activo.
- **Pasos:**
  1. Pulsar «Nueva consulta».
  2. Capturar peso 68.5 y talla 162.
  3. Guardar.
- **Resultado esperado 1:** El IMC se calcula en vivo: 26.1 Preobesidad.
- **Resultado esperado 2:** La consulta aparece en el historial con su fecha, de la más reciente a la más antigua.
- **Resultado esperado 3:** El IMC no se almacena: lo calcula el servidor.
- **Evidencia:** `flujo-e2e.mjs`: «consulta»; consulta desde una cita: «consulta desde la cita» (IMC 25.7).
- **Evaluación:** Aprobada

## PA-11
- **Código:** PA-11
- **Historia:** HU-11 Citas en calendario
- **Condiciones:** Existe un paciente activo.
- **Pasos:**
  1. En la agenda, pulsar una franja libre y agendar una cita.
  2. Confirmarla desde el detalle.
  3. Arrastrarla una hora hacia abajo.
  4. Agendar otra cita en el mismo horario.
- **Resultado esperado 1:** La cita aparece en el calendario con el color de su estado.
- **Resultado esperado 2:** La cita se reprograma a las 11:00.
- **Resultado esperado 3:** El empalme responde 409: «El horario se empalma con la cita de {paciente} ({hh:mm} – {hh:mm}). Elige otro horario.»; una cita cancelada libera el horario.
- **Evidencia:** `flujo-e2e.mjs`: pasos de agenda; transiciones, cancelación y carrera con `AgendaIntegrationTest`.
- **Evaluación:** Aprobada

## PA-12
- **Código:** PA-12
- **Historia:** HU-12 Recordatorios por correo
- **Condiciones:** Paciente con correo de contacto y una cita en las próximas 24 horas; la tarea corre con `RECORDATORIOS_CRON` frecuente.
- **Pasos:**
  1. Agendar la cita.
  2. Abrir Mailpit (`http://localhost:8025`).
  3. Esperar otro ciclo de la tarea.
- **Resultado esperado 1:** Llega un correo «Recordatorio de tu cita de hoy» con fecha, hora, lugar y consultorio.
- **Resultado esperado 2:** El correo está a nombre del consultorio (con el nombre editado en PA-13).
- **Resultado esperado 3:** No llega un segundo correo.
- **Evidencia:** `flujo-e2e.mjs`: «recordatorio»; ejecución simultánea de la tarea con `RecordatorioIntegrationTest`.
- **Evaluación:** Aprobada

## PA-13
- **Código:** PA-13
- **Historia:** HU-13 Perfil del consultorio
- **Condiciones:** Sesión iniciada.
- **Pasos:**
  1. Abrir «Mi consultorio».
  2. Cambiar nombre, teléfono, dirección y cédula, y guardar.
  3. Agregar un bloque de horario y luego uno que se traslape.
- **Resultado esperado 1:** Los cambios se guardan y el nombre nuevo aparece en el menú lateral.
- **Resultado esperado 2:** El nombre nuevo aparece en el correo de recordatorio (PA-12).
- **Resultado esperado 3:** El bloque traslapado se rechaza con 409.
- **Evidencia:** `flujo-e2e.mjs`: «consultorio» y «horarios».
- **Evaluación:** Aprobada

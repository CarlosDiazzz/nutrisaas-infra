# Sprint 1 — Codificación

## Actividades realizadas

| Historia | Puntos | Backend | Web |
|---|---|---|---|
| HU-02 Modelo de datos | — | Migración V1 con Flyway, `ddl-auto=validate`, prueba con Testcontainers (extensiones y restricción `citas_sin_empalme`), traducción de SQLSTATE a `ProblemDetail` | — |
| HU-05 Registro | 5 | Registro transaccional de consultorio + usuario + nutriólogo | Pantalla de registro |
| HU-06 Inicio de sesión | 5 | JWT de 15 min, renovación con rotación y revocación de familia, Argon2id, bloqueo a los 5 intentos, bitácora | Login, sesión en memoria, renovación automática, rutas protegidas, inicio |
| HU-07 Registrar paciente | 3 | Alta con consentimiento, expediente vacío y bitácora en una transacción | Modal de nuevo paciente |
| HU-08 Consultar, editar y dar de baja | 3 | Búsqueda con la expresión del índice trigram, filtro, paginación, baja lógica | Listado, búsqueda con debounce, edición, baja con confirmación |
| HU-09 Expediente clínico | 5 | Expediente 1:1, alergias, catálogo de niveles de actividad | Antecedentes y alergias |
| HU-10 Consulta y mediciones | 5 | Consulta + medición; edad, IMC y clasificación OMS calculados | Nueva consulta con IMC en vivo, historial |
| HU-11 Citas | 8 | Citas por nutriólogo, transiciones en la entidad, empalme con mensaje y restricción de base | Calendario FullCalendar, agendar, reprogramar (también arrastrando), detalle por estado |
| HU-12 Recordatorios | 5 | Tarea cada hora con `SKIP LOCKED`, plantilla HTML y `EnviadorCorreo` SMTP | — |
| HU-13 Consultorio | 3 | Datos, perfil profesional y reemplazo transaccional de horarios | Pantalla Mi consultorio |

Además: sistema de diseño y componentes compartidos, `scripts/capturas.mjs` y `scripts/flujo-e2e.mjs` (Playwright), Mailpit en el entorno local.

## Fragmentos representativos

### 1. Registro transaccional (HU-05)

Crear el consultorio, la cuenta y el nutriólogo responsable es una sola transacción: si algo falla (por ejemplo, el correo ya existe), no queda nada a medias. El correo repetido se detecta antes de crear el consultorio.

`src/main/java/mx/nutrisaas/auth/service/impl/AuthServiceImpl.java` (líneas 87–96):

```java
    @Override
    @Transactional
    public ResultadoSesion registrar(RegistroRequest solicitud) {
        Usuario usuario = usuarios.crear(solicitud.email(), solicitud.password(), RolUsuario.NUTRIOLOGO);
        Consultorio consultorio = consultorios.crear(solicitud.consultorio());
        Nutriologo nutriologo = nutriologos.crearResponsable(
                usuario, consultorio.getId(), solicitud.nombre(), solicitud.primerApellido(), solicitud.segundoApellido());
        registrarLogin(ResultadoBitacora.EXITO, usuario.getId(), consultorio.getId());
        return abrirSesion(usuario, nutriologo, consultorio, UUID.randomUUID());
    }
```

`src/main/java/mx/nutrisaas/usuario/service/impl/UsuarioServiceImpl.java` (líneas 26–34):

```java
    @Override
    @Transactional
    public Usuario crear(String email, String contrasenaPlana, RolUsuario rol) {
        String emailNormalizado = normalizar(email);
        if (repositorio.existsByEmail(emailNormalizado)) {
            throw new ConflictoException("Ya existe una cuenta con este correo.");
        }
        return repositorio.save(new Usuario(emailNormalizado, codificador.encode(contrasenaPlana), rol));
    }
```

### 2. Rotación del token de renovación (HU-06)

Cada renovación marca el token usado y emite otro de la misma familia. Si llega un token que ya se usó, se asume robo: se revoca toda la familia. El `SELECT … FOR UPDATE` serializa dos renovaciones simultáneas del mismo token, y `noRollbackFor` conserva la revocación aunque se responda 401.

`src/main/java/mx/nutrisaas/auth/service/impl/AuthServiceImpl.java` (líneas 129–152):

```java
    // Si se detecta la reutilización de un token, la revocación de la familia debe confirmarse.
    @Override
    @Transactional(noRollbackFor = NoAutenticadoException.class)
    public ResultadoSesion renovar(String tokenRenovacion) {
        Instant ahora = reloj.instant();
        RefreshToken token = tokensDeRenovacion
                .buscarParaActualizar(TokenRenovacion.hash(tokenRenovacion))
                .orElseThrow(() -> new NoAutenticadoException(MENSAJE_SESION_EXPIRADA));

        if (token.fueUsado()) {
            tokensDeRenovacion.revocarFamilia(token.getFamilia(), ahora);
            throw new NoAutenticadoException(MENSAJE_SESION_EXPIRADA);
        }
        if (token.estaRevocadoOExpirado(ahora)) {
            throw new NoAutenticadoException(MENSAJE_SESION_EXPIRADA);
        }
        Usuario usuario = usuarios.obtener(token.getUsuarioId());
        if (!usuario.isActivo() || usuario.getRol() != RolUsuario.NUTRIOLOGO) {
            throw new NoAutenticadoException(MENSAJE_SESION_EXPIRADA);
        }
        token.marcarUsado(ahora);
        Nutriologo nutriologo = nutriologos.obtenerPorUsuarioId(usuario.getId());
        return abrirSesion(usuario, nutriologo, consultorios.obtener(nutriologo.getConsultorioId()), token.getFamilia());
    }
```

`src/main/java/mx/nutrisaas/auth/repository/RefreshTokenRepository.java` (líneas 16–19):

```java
    /** {@code SELECT … FOR UPDATE}: dos renovaciones simultáneas del mismo token se serializan. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select t from RefreshToken t where t.tokenHash = :hash")
    Optional<RefreshToken> buscarParaActualizar(@Param("hash") String hash);
```

### 3. `TenantContext` y filtro JWT (HU-06)

El consultorio de la petición sale únicamente del JWT validado: el filtro deja al usuario en el `SecurityContext` y `TenantContext` lo lee de ahí. Ningún controlador ni servicio acepta un `consultorioId` de la petición.

`src/main/java/mx/nutrisaas/shared/tenant/TenantContext.java`:

```java
package mx.nutrisaas.shared.tenant;

import mx.nutrisaas.shared.exception.AccesoDenegadoException;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

/**
 * Identifica el consultorio (tenant) de la petición actual.
 *
 * <p>El {@code consultorioId} sale <b>solo</b> del JWT ya validado; nunca del body,
 * de un {@code @PathVariable} ni de un {@code @RequestParam}. Toda consulta de datos
 * de un consultorio debe filtrar por este valor.
 */
public final class TenantContext {

    private TenantContext() {}

    public static UsuarioAutenticado usuarioActual() {
        Authentication autenticacion = SecurityContextHolder.getContext().getAuthentication();
        if (autenticacion != null && autenticacion.getPrincipal() instanceof UsuarioAutenticado usuario) {
            return usuario;
        }
        throw new AccesoDenegadoException("No hay un usuario autenticado en la petición.");
    }

    public static Long consultorioIdActual() {
        Long consultorioId = usuarioActual().consultorioId();
        if (consultorioId == null) {
            throw new AccesoDenegadoException("El usuario no pertenece a ningún consultorio.");
        }
        return consultorioId;
    }

    public static Long usuarioIdActual() {
        return usuarioActual().id();
    }
}
```

`src/main/java/mx/nutrisaas/auth/security/JwtAuthenticationFilter.java` (líneas 33–42):

```java
    @Override
    protected void doFilterInternal(
            HttpServletRequest peticion, HttpServletResponse respuesta, FilterChain cadena)
            throws ServletException, IOException {
        String encabezado = peticion.getHeader(HttpHeaders.AUTHORIZATION);
        if (encabezado != null && encabezado.startsWith(PREFIJO_BEARER)) {
            jwtService.validar(encabezado.substring(PREFIJO_BEARER.length())).ifPresent(this::autenticar);
        }
        cadena.doFilter(peticion, respuesta);
    }
```

### 4. Validación de empalme y transiciones de `Cita` (HU-11)

Las transiciones de estado viven en la entidad (`EstadoCita` y `Cita.cambiarEstado`). El servicio valida el empalme para dar un mensaje con el paciente con el que choca; la restricción `citas_sin_empalme` de la base cubre las peticiones simultáneas.

`src/main/java/mx/nutrisaas/agenda/domain/EstadoCita.java`:

```java
package mx.nutrisaas.agenda.domain;

import java.util.EnumSet;
import java.util.Set;

/**
 * Estados de una cita y sus transiciones válidas. ATENDIDA, CANCELADA y NO_ASISTIO son finales.
 */
public enum EstadoCita {
    PROGRAMADA,
    CONFIRMADA,
    ATENDIDA,
    CANCELADA,
    NO_ASISTIO;

    private static final Set<EstadoCita> DESDE_PROGRAMADA = EnumSet.of(CONFIRMADA, CANCELADA, NO_ASISTIO, ATENDIDA);
    private static final Set<EstadoCita> DESDE_CONFIRMADA = EnumSet.of(CANCELADA, NO_ASISTIO, ATENDIDA);

    public boolean puedePasarA(EstadoCita destino) {
        return switch (this) {
            case PROGRAMADA -> DESDE_PROGRAMADA.contains(destino);
            case CONFIRMADA -> DESDE_CONFIRMADA.contains(destino);
            case ATENDIDA, CANCELADA, NO_ASISTIO -> false;
        };
    }

    /** Solo las citas pendientes (programadas o confirmadas) se pueden reprogramar y reciben recordatorio. */
    public boolean estaPendiente() {
        return this == PROGRAMADA || this == CONFIRMADA;
    }
}
```

`src/main/java/mx/nutrisaas/agenda/domain/Cita.java` (líneas 63–70):

```java
    /** Cambia de estado si la transición es válida; si no, responde 409. */
    public void cambiarEstado(EstadoCita nuevo) {
        if (!estado.puedePasarA(nuevo)) {
            throw new ConflictoException(
                    "No se puede cambiar una cita " + etiqueta(estado) + " a " + etiqueta(nuevo) + ".");
        }
        estado = nuevo;
    }
```

`src/main/java/mx/nutrisaas/agenda/service/impl/AgendaServiceImpl.java` (líneas 161–174):

```java
    /** Mensaje claro para el caso común; dos peticiones simultáneas las detiene la restricción de la base. */
    private void validarSinEmpalme(Long nutriologoId, Instant inicio, Instant fin, Long excluirId) {
        List<Cita> empalmadas =
                citas.buscarEmpalmadas(TenantContext.consultorioIdActual(), nutriologoId, inicio, fin, excluirId);
        if (empalmadas.isEmpty()) {
            return;
        }
        Cita otra = empalmadas.get(0);
        ZoneId zona = consultorios.zonaHorariaActual();
        String paciente = pacientes.nombresCompletos(List.of(otra.getPacienteId())).get(otra.getPacienteId());
        throw new ConflictoException("El horario se empalma con la cita de " + paciente + " ("
                + FORMATO_HORA.withZone(zona).format(otra.getInicio()) + " – "
                + FORMATO_HORA.withZone(zona).format(otra.getFin()) + "). Elige otro horario.");
    }
```

### 5. Consulta desde una cita (HU-10, HU-11)

Guardar la consulta, su medición y el cambio de la cita a ATENDIDA ocurre en una sola transacción. La cita se atiende primero: si está cancelada o es de otro paciente, no se crea nada.

`src/main/java/mx/nutrisaas/consulta/service/impl/ConsultaServiceImpl.java` (líneas 66–101):

```java
    @Override
    @Transactional
    public ConsultaResponse registrar(Long pacienteId, ConsultaRequest solicitud) {
        Paciente paciente = pacientes.obtenerDelConsultorio(pacienteId);
        if (!paciente.estaActivo()) {
            throw new ReglaDeNegocioException("El paciente está dado de baja; no se pueden registrar consultas.");
        }
        // Primero la cita: si no se puede atender (cancelada, de otro paciente) no se crea nada.
        if (solicitud.citaId() != null) {
            agenda.marcarAtendida(solicitud.citaId(), pacienteId);
        }
        Consulta consulta = new Consulta(
                paciente.getConsultorioId(),
                paciente.getId(),
                TenantContext.usuarioIdActual(),
                solicitud.citaId(),
                reloj.instant(),
                limpiar(solicitud.motivo()),
                limpiar(solicitud.notas()));
        consulta.asignarMedicion(new Medicion(
                consulta,
                solicitud.pesoKg(),
                solicitud.tallaCm(),
                solicitud.cinturaCm(),
                solicitud.caderaCm(),
                solicitud.porcentajeGrasa()));
        consultas.save(consulta);
        bitacora.registrarAlConfirmar(
                AccionBitacora.REGISTRAR_CONSULTA,
                ResultadoBitacora.EXITO,
                TenantContext.usuarioIdActual(),
                paciente.getConsultorioId(),
                "CONSULTA",
                consulta.getId());
        return mapper.aResponse(consulta);
    }
```

### 6. Tarea de recordatorios con `SKIP LOCKED` (HU-12)

Cada hora se seleccionan las citas de las próximas 24 horas que aún no tienen recordatorio. `FOR UPDATE … SKIP LOCKED` evita que dos ejecuciones (o dos instancias) tomen la misma cita; el correo se envía y la marca se guarda en la misma transacción.

`src/main/java/mx/nutrisaas/agenda/repository/RecordatorioRepository.java` (líneas 17–39):

```java
    // SKIP LOCKED: si otra instancia ya tomó una cita, esta la salta y no se envía dos veces.
    private static final String SELECCIONAR_Y_BLOQUEAR = """
            SELECT c.id, c.inicio, c.fin, p.nombre AS paciente_nombre, p.email_contacto,
                   k.nombre AS consultorio, k.zona_horaria, k.telefono, k.direccion,
                   concat_ws(' ', n.nombre, n.primer_apellido, n.segundo_apellido) AS nutriologo
            FROM citas c
            JOIN pacientes p ON p.id = c.paciente_id AND p.consultorio_id = c.consultorio_id
            JOIN consultorios k ON k.id = c.consultorio_id
            JOIN nutriologos n ON n.usuario_id = c.nutriologo_id
            WHERE c.estado IN ('PROGRAMADA', 'CONFIRMADA')
              AND c.recordatorio_enviado_en IS NULL
              AND c.inicio > :ahora AND c.inicio <= :limite
              AND p.email_contacto IS NOT NULL AND p.fecha_baja IS NULL
            ORDER BY c.inicio
            LIMIT :lote
            FOR UPDATE OF c SKIP LOCKED
            """;

    private final JdbcClient jdbc;

    public RecordatorioRepository(JdbcClient jdbc) {
        this.jdbc = jdbc;
    }
```

`src/main/java/mx/nutrisaas/agenda/service/impl/RecordatorioServiceImpl.java` (líneas 46–64):

```java
    @Override
    @Transactional
    public int enviarPendientes() {
        Instant ahora = reloj.instant();
        List<CitaPorRecordar> pendientes =
                repositorio.bloquearPendientes(ahora, ahora.plus(anticipacion), tamanoDelLote);
        int enviados = 0;
        for (CitaPorRecordar cita : pendientes) {
            try {
                enviador.enviar(plantilla.armar(cita, ahora));
                repositorio.marcarEnviado(cita.id(), ahora);
                enviados++;
            } catch (CorreoNoEnviadoException ex) {
                // Se reintenta en la siguiente ejecución: la cita sigue sin marca de envío. Solo se registra el id.
                log.warn("No se pudo enviar el recordatorio de la cita {}", cita.id(), ex);
            }
        }
        return enviados;
    }
```

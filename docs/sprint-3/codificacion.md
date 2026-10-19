# Codificación del Sprint 3 (insumo del Capítulo IV, Iteración 3)

Resumen de las clases y componentes principales de cada historia y cinco fragmentos de código con el principio o patrón que aplican. Las rutas son relativas a `nutrisaas-backend/src/main/java/mx/nutrisaas/` (backend), `nutrisaas-web/src/` (web) y `nutrisaas-mobile/src/` (móvil). Los diagramas están en [`diagramas/`](diagramas/).

## 1. Clases y componentes principales por historia

### HU-23 · Invitar paciente a la aplicación móvil (3 pts)

| Clase | Responsabilidad |
|---|---|
| `invitaciones/domain/Invitacion` | Entidad con el **hash** del código (nunca el código), vigencia de 7 días y los estados calculados `estaVigente`, `revocar` y `aceptar`. |
| `invitaciones/service/CodigoInvitacion` | Genera con `SecureRandom` el código de 8 caracteres (alfabeto sin ambiguos), lo normaliza (mayúsculas, sin guion) y calcula su SHA-256. |
| `invitaciones/service/impl/InvitacionServiceImpl` | Invitar, reenviar (revoca la pendiente en la misma transacción), revocar y consultar el estado de la cuenta móvil (`SIN_CUENTA`, `PENDIENTE`, `VENCIDA`, `ACTIVA`). |
| `invitaciones/service/impl/ActivacionServiceImpl` | Activa con el código: crea o restablece la cuenta, enlaza al paciente y abre sesión, todo en una transacción. |
| `invitaciones/service/LimitadorActivaciones` | Máximo 10 activaciones fallidas por IP cada 15 minutos (Resilience4j en memoria); el siguiente intento responde 429. |
| `auth/service/SesionService`, `CredencialesService` | Lógica de tokens de renovación (rotación, familia, reutilización) y de contraseñas, **extraída** de la web del Sprint 1 para compartirla con el móvil sin copiarla. |
| `web: features/pacientes/components/AplicacionMovilCard` | Tarjeta «Aplicación móvil» del expediente: insignia de estado y acciones «Invitar a la app», «Reenviar», «Revocar» y «Restablecer acceso». |
| `mobile: features/auth/screens/ActivarScreen` | Pantalla de activación con correo, código `XXXX-XXXX` y contraseña (React Hook Form + Zod). |

### HU-24 · Inicio de sesión e inicio de la app (8 pts)

| Clase | Responsabilidad |
|---|---|
| `auth/controller/AuthMovilController`, `AuthMovilServiceImpl` | `login`, `refresh` y `logout` móviles. El token de renovación viaja en el cuerpo y dura 30 días. Solo entran cuentas `PACIENTE`. |
| `auth/security/JwtService` (claims) | El JWT del paciente lleva `sub`, `rol`, `consultorioId` y `pacienteId`. |
| `shared/tenant/TenantContext.pacienteIdActual()` | El paciente se toma **solo del JWT**, nunca de la URL ni del cuerpo. |
| `config/SecurityConfig` | Roles separados por URL: `/api/paciente/**` solo `PACIENTE`; el resto, `NUTRIOLOGO` o `ADMIN`. |
| `apppaciente/service/impl/InicioPacienteServiceImpl`, `PerfilPacienteServiceImpl` | `GET /api/paciente/inicio` (próxima cita, menú de hoy, último peso, avisos sin leer) y `GET /api/paciente/yo`. |
| `mobile: app/(auth)`, `app/(app)/(tabs)` + `features/auth/components/SesionProvider` | Expo Router con `Stack.Protected`: sin sesión solo se ven las pantallas de `(auth)`. |
| `mobile: api/httpClient`, `api/renovarSesion`, `auth/sesionEnMemoria`, `auth/tokenStorage` | Cliente HTTP con renovación única; token de acceso en memoria y de renovación en `expo-secure-store`. |
| `mobile: components/ui/*` (16 componentes), `theme/tokens.ts` | Biblioteca de componentes con los tokens del diseño. |

### HU-25 · Plan nutricional en la app (5 pts)

| Clase | Responsabilidad |
|---|---|
| `apppaciente/service/impl/PlanMovilServiceImpl` | Arma el plan vigente (solo `VIGENTE`, con la zona horaria del consultorio): distribución, menú de los 7 días con porciones multiplicadas y energía por tiempo. Reutiliza `FormatoPorcion` y `ReglasAlergenos` del Sprint 2. |
| `apppaciente/service/impl/PacienteActual` | Resuelve al paciente de la sesión y su consultorio. |
| `mobile: features/plan/screens/PlanScreen` | Selector de día (hoy por defecto), pestañas «Menú» y «Equivalentes», avisos de alergia y estado vacío «Tu nutrióloga aún no activa tu plan.» |

### HU-26 · Registrar peso (3 pts) y HU-27 · Progreso (5 pts)

| Clase | Responsabilidad |
|---|---|
| `progreso/service/impl/RegistroPesoServiceImpl` | `PUT`/`DELETE /api/paciente/registros/{fecha}`: crea, actualiza o borra el registro del día; rechaza fechas futuras y de más de 90 días. |
| `progreso/domain/RegistroProgreso` | Un registro por día (`UNIQUE (paciente_id, fecha)`). |
| `progreso/service/impl/ProgresoPacienteServiceImpl` | Combina consultas y registros en una serie, decide quién gana cuando comparten día y calcula el resumen (inicio, actual, cambio). |
| `progreso/controller/ProgresoPacienteController`, `ProgresoNutriologoController` | La misma serie para el paciente y para la pestaña Progreso de la web. |
| `web: features/pacientes/components/ProgresoTab`, `utils/progreso` | Pestaña Progreso del expediente: rangos, gráfica de peso y tabla. |
| `mobile: features/progreso/screens/ProgresoScreen`, `components/GraficaPeso`, `HojaRegistrarPeso` | Gráfica (`react-native-gifted-charts`), rangos y la hoja «Registrar mi peso» que usan Inicio, Progreso y la notificación semanal. |

### HU-28 · Notificaciones push (8 pts)

| Clase | Responsabilidad |
|---|---|
| `notificaciones/domain/Notificacion`, `DispositivoPush` | La bandeja del paciente (tipo, título, mensaje, referencia, leída) y los teléfonos con su token de Expo. |
| `notificaciones/service/impl/NotificacionServiceImpl` | `notificar(...)` guarda la fila **dentro de la transacción** del evento y publica `NotificacionCreada`. También lista, marca leídas y cuenta las no leídas. |
| `notificaciones/service/impl/EnvioPushListener` | Envía el push **después del commit** y en otro hilo. |
| `notificaciones/push/NotificadorPush` (puerto), `ExpoPushAdaptador` | Lotes de hasta 100, tiempo máximo de 5 s, token de acceso opcional; un ticket `DeviceNotRegistered` borra el dispositivo. |
| `planes/service/AvisoPlanActivado`, `agenda/service/TextoPushCita` | Textos y disparadores de los avisos `PLAN` y `CITA`. |
| `progreso/tarea/TareaProgresoSemanal`, `RecordatorioProgresoServiceImpl`, `PacientesSinRegistroRepository` | Aviso `PROGRESO`: lunes 9:00 en la zona de cada consultorio, solo con plan vigente y sin registro en 7 días (`FOR UPDATE SKIP LOCKED` y revisión final contra ejecuciones simultáneas). |
| `config/PushConfig` | Ejecutor propio `pushExecutor` para que un Expo lento no ocupe los hilos de la API. |
| `mobile: features/notificaciones/push/registroPush`, `pushNativo`, `destino`, `hooks/useAbrirNotificacion` | Registro del dispositivo (canal antes del permiso), toque de la notificación y su destino. |
| `mobile: features/notificaciones/screens/AvisosScreen` | Bandeja paginada con «Marcar todo como leído»; la campana del Inicio la abre. |
| `mobile: auth/ganchosDeSesion` | Al cerrar sesión, el dispositivo se quita **antes** de revocar la sesión. |

## 2. Fragmentos de código

### 2.1 Activar la cuenta con el código · transacción única y respuesta uniforme

`invitaciones/service/impl/ActivacionServiceImpl.java`. **Principio:** responsabilidad única con colaboradores por **inyección de dependencias** (límite, cuentas, sesión); **seguridad por diseño**: cualquier causa de rechazo produce el mismo mensaje y cuenta como fallo.

```java
@Override
@Transactional
public SesionMovilResponse activar(ActivarCuentaRequest solicitud, String ip) {
    limitador.verificarDisponible(ip);
    Instant ahora = reloj.instant();
    String email = solicitud.email().trim().toLowerCase(Locale.ROOT);
    Invitacion invitacion = invitaciones
            .buscarParaActualizar(CodigoInvitacion.hash(CodigoInvitacion.normalizar(solicitud.codigo())))
            .filter(i -> i.estaVigente(ahora) && i.getEmail().equals(email))
            .orElse(null);
    Paciente paciente = invitacion == null
            ? null
            : cuentas.obtener(invitacion.getConsultorioId(), invitacion.getPacienteId());
    if (paciente == null || !paciente.estaActivo()) {
        limitador.registrarFallo(ip);
        throw new SolicitudInvalidaException(MENSAJE_CODIGO_INVALIDO);
    }
    invitacion.aceptar(ahora);
    Usuario usuario = paciente.getUsuarioId() == null
            ? crearCuenta(email, solicitud.password(), paciente)
            : restablecerContrasena(paciente.getUsuarioId(), solicitud.password());
    return authMovil.abrirSesion(usuario, paciente);
}
```

El mismo método sirve para «olvidé mi contraseña»: si el paciente ya tenía cuenta, solo se restablece la contraseña. La bitácora se registró con `registrarAlConfirmar` y se omitió del fragmento por espacio.

### 2.2 Renovación del token en `httpClient` del móvil · una sola renovación compartida

`mobile: api/httpClient.ts` y `api/renovarSesion.ts`. **Patrón:** **interceptor** (cadena de responsabilidad) y **promesa compartida** (*single-flight*); **inversión de dependencias**: el cliente HTTP no conoce a React, la sesión le registra qué hacer al expirar.

```ts
httpClient.interceptors.response.use(
  (respuesta) => respuesta,
  async (error: AxiosError<ProblemDetail>) => {
    const peticion = error.config as PeticionReintentable | undefined;
    if (!debeRenovar(error, peticion)) {
      throw normalizarError(error);
    }
    peticion._reintentada = true;
    if (await renovarSesion()) {
      peticion.headers.Authorization = `Bearer ${obtenerTokenAcceso()}`;
      return httpClient(peticion);
    }
    await manejadorDeSesion.alExpirar();
    throw normalizarError(error);
  },
);

let renovacionEnCurso: Promise<boolean> | null = null;

export function renovarSesion(): Promise<boolean> {
  renovacionEnCurso ??= ejecutarRenovacion().finally(() => {
    renovacionEnCurso = null;
  });
  return renovacionEnCurso;
}
```

Si varias peticiones reciben un 401 a la vez, comparten la misma renovación: el servidor rota el token en cada uso y una segunda renovación con el token ya usado cerraría toda la sesión (detección de reutilización).

### 2.3 Servicio de progreso · combinar consultas y registros sin guardar nada nuevo

`progreso/service/impl/ProgresoPacienteServiceImpl.java`. **Principio:** **abierto/cerrado** y responsabilidad única: la serie se **calcula** a partir de dos fuentes existentes; las reglas de desempate viven en funciones puras y pequeñas.

```java
consultas.historialDelPaciente(consultorioId, pacienteId).forEach(consulta -> candidatos.add(new Candidato(
        consulta.getFecha().atZone(zona).toLocalDate(), consulta.getFecha().toEpochMilli(),
        consulta.getMedicion().getPesoKg(), consulta.getMedicion().getCinturaCm(), null, Origen.CONSULTA)));
for (RegistroProgreso registro : registros.findByPacienteIdAndConsultorioIdOrderByFechaAsc(pacienteId, consultorioId)) {
    candidatos.add(new Candidato(
            registro.getFecha(), 0, registro.getPesoKg(), registro.getCinturaCm(), registro.getNotas(), Origen.PACIENTE));
}

private static Candidato gana(Candidato a, Candidato b) {
    if (a.origen() != b.origen()) {
        return a.origen() == Origen.CONSULTA ? a : b;   // en un mismo día gana la consulta
    }
    return a.instante() >= b.instante() ? a : b;        // si no, la más reciente
}
```

Cada día tiene un solo punto visible; los demás se conservan marcados como `oculto` (la lista de registros los sigue mostrando). El resumen (inicio, actual y cambio con un decimal) se calcula solo con los visibles.

### 2.4 Oyente `AFTER_COMMIT` del push · el envío nunca rompe la operación

`notificaciones/service/impl/EnvioPushListener.java`. **Patrón:** **observador** (evento de dominio) con **puerto y adaptador** (`NotificadorPush` ← `ExpoPushAdaptador`); **inversión de dependencias**: el servicio de notificaciones no sabe que existe Expo.

```java
// fallbackExecution: también se envía si quien notifica lo hace fuera de una transacción.
@Async(PushConfig.EJECUTOR_PUSH)
@TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
public void alCrearseUnaNotificacion(NotificacionCreada evento) {
    List<DispositivoPush> destinos = dispositivos.findByUsuarioId(evento.usuarioId());
    if (destinos.isEmpty()) {
        return;
    }
    try {
        procesar(evento, destinos);
    } catch (RuntimeException ex) {
        log.error("No se pudo enviar el push de la notificación {}", evento.notificacionId(), ex);
    }
}

private void procesar(NotificacionCreada evento, List<DispositivoPush> destinos) {
    // …arma un MensajePush por dispositivo…
    for (ResultadoPush resultado : notificador.enviar(mensajes)) {
        if (resultado.estado() == Estado.DISPOSITIVO_NO_REGISTRADO) {
            servicioDeDispositivos.quitarPorToken(resultado.token());
        }
    }
}
```

La fila de la bandeja se guarda en la transacción del plan o la cita; si se hace *rollback* no se envía nada, y si Expo falla, el plan y el aviso ya quedaron guardados.

### 2.5 Navegación al tocar una notificación · tabla de destinos y atención única

`mobile: features/notificaciones/push/destino.ts` y `hooks/useAbrirNotificacion.ts`. **Principio:** **abierto/cerrado** (un tipo nuevo es un `case` más) y funciones puras que se prueban sin React.

```ts
export function destinoDeNotificacion(tipo: unknown): Href | null {
  switch (tipo) {
    case 'CITA':
      return '/';
    case 'PLAN':
      return '/plan';
    case 'PROGRESO':
      return { pathname: '/progreso', params: { registrar: String(Date.now()) } };
    default:
      return null;
  }
}

const abrir = (respuesta: RespuestaDeNotificacion) => {
  const identificador = respuesta.notification.request.identifier;
  if (identificador === ultimaAtendida) return;
  ultimaAtendida = identificador;
  const destino = destinoDeNotificacion(respuesta.notification.request.content.data?.tipo);
  if (destino) router.navigate(destino);
};
```

El parámetro `registrar` cambia en cada toque para que la hoja de registrar el peso se abra también si ya se había abierto antes. La respuesta con la que se abrió la app sigue disponible hasta que llega otra, por eso se atiende **una sola vez** (`ultimaAtendida`).

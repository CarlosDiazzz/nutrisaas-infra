# Codificación del Sprint 4 (insumo del Capítulo IV, Iteración 4)

Resumen de las clases y componentes principales de cada historia y los fragmentos de código con el principio o patrón que aplican. **Los fragmentos se copiaron del código real** (de `develop`, el 15/11/2026) con su ruta y líneas; cada uno tiene como máximo 25 líneas y los puntos suspensivos (`// …` o `# …`) indican las líneas omitidas. Las rutas son relativas a `nutrisaas-backend/src/main/java/mx/nutrisaas/` (backend), `nutrisaas-web/src/` (web), `nutrisaas-mobile/` (móvil) y `nutrisaas-infra/` (infra).

## 1. Clases y componentes principales por historia

### HU-30 · Gestión de suscripción del nutriólogo (8 pts)

| Clase | Responsabilidad |
|---|---|
| `suscripciones/domain/CalculadoraSituacion` | **Dominio puro**: a partir de los periodos no cancelados y del día calcula la situación (`PRUEBA`, `PRUEBA_POR_VENCER`, `AL_CORRIENTE`, `POR_VENCER`, `VENCIDA`, `SUSPENDIDO`), cuándo vence y los días restantes. Sigue los periodos contiguos: un periodo futuro ya pagado evita el «por vencer». |
| `suscripciones/service/impl/SituacionSuscripcionServiceImpl` | Obtiene la situación con una caché Caffeine por consultorio (con una vigencia configurable) y la **invalida al terminar la transacción** que cambia periodos. La fecha de «hoy» sale de la zona horaria del consultorio, no de la del servidor. |
| `suscripciones/filtro/SuscripcionFiltro` | Filtro de Spring Security: si el consultorio está vencido, rechaza con `403 SUSCRIPCION_VENCIDA` toda escritura (`POST`, `PUT`, `PATCH`, `DELETE`) del nutriólogo; si está suspendido, rechaza todo. Los `GET` y `/api/auth/**` y `/api/suscripcion/**` pasan siempre. |
| `suscripciones/service/impl/GestionSuscripcionServiceImpl` | Registrar pago, cambiar de plan (con revisión de límites), historial y catálogo de planes, con bloqueo del consultorio para serializar operaciones simultáneas. |
| `suscripciones/service/impl/LimitesPlanServiceImpl` | `verificarAltaDePaciente`: bloquea el consultorio y rechaza con `409 LIMITE_PACIENTES` el alta que pasaría del máximo del plan; dos altas simultáneas con 29 activos dan exactamente un 201 y un 409. |
| `suscripciones/service/impl/AvisoVencimientoServiceImpl` | Tarea programada que envía los avisos de 7 días y de 1 día por correo, una sola vez por periodo y a la hora local del consultorio. |
| `suscripciones/controller/SuscripcionController` | `GET /api/suscripcion`, `GET /api/suscripcion/planes` y `POST /api/suscripcion/solicitudes` (correo al administrador y bitácora). |
| `db/migration/V4__operacion_suscripciones.sql`, `V4_1__bitacora_detalle.sql` | V4 agrega `max_nutriologos` al catálogo de planes, crea `pagos_suscripcion` (un pago = un periodo) y da 30 días de prueba a los consultorios que ya existían; V4_1 añade el detalle opcional de la bitácora de administración. La situación **no se guarda**: se calcula. |
| `web: shared/suscripcion/*` | `BannerSuscripcion`, `BotonEscritura`, `useSoloLectura` y `ModalSuscripcionVencida`: el banner por situación, los botones de escritura desactivados y la red de seguridad que abre el modal cuando el servidor rechaza una escritura. |
| `web: features/consultorio/components/SuscripcionTab` | Pestaña «Suscripción» de Mi consultorio: plan, periodo, uso, «¿Cómo pagar?» y solicitud de cambio de plan; sigue disponible con la suscripción vencida. |

### HU-29 · Panel del administrador (5 pts)

| Clase | Responsabilidad |
|---|---|
| `admin/controller/Admin*Controller` (4) | Resumen, consultorios, planes y bitácora, todos con `@PreAuthorize("hasRole('ADMIN')")`. |
| `admin/service/impl/ConsultoriosAdminServiceImpl` | Detalle, historial, **registrar pago**, cambiar plan, suspender (con motivo, revoca las sesiones del personal) y reactivar; cada acción deja su rastro en la bitácora. |
| `admin/service/impl/ResumenAdminServiceImpl`, `admin/repository/EstadisticasAdminRepository` | Métricas del panel (activos, ingreso mensual recurrente, por vencer, suspendidos o vencidos) y la serie de consultorios por mes, con consultas de **agregación** (`count(*)`): el administrador no lee pacientes. |
| `admin/service/impl/PlanesAdminServiceImpl` | Catálogo de planes: crear, editar y desactivar (nunca el último activo; cambiar un precio no altera los periodos ya pagados). |
| `admin/runner/PrimerAdministradorRunner` | Crea el primer administrador al arrancar desde `NUTRISAAS_ADMIN_*` solo si no existe ninguno. |
| `test: admin/ArquitecturaAdminTest` | **ArchUnit**: el módulo `admin` no puede depender de los módulos clínicos ni de repositorios ajenos; garantiza por diseño que el administrador no ve datos clínicos. |
| `web: layouts/AdminLayout`, `features/admin/*` | Layout propio, rutas `/admin/**` con `RutaPorRol`, panel con gráfica, lista de consultorios con filtros en la URL, detalle con los modales de pago, cambio de plan y suspensión, planes y bitácora. |

### HU-33 · Respaldo automático de la base de datos (3 pts)

| Pieza | Responsabilidad |
|---|---|
| `nutrisaas-infra/respaldo/Dockerfile` | PostgreSQL 18 (misma versión mayor), `age`, `rclone`, usuario sin privilegios; sin `gosu` (CVE) y con los paquetes actualizados. |
| `respaldo/respaldar.sh` | `pg_dump -Fc \| age` (llave pública), manifiesto, suma SHA-256, copia local y externa (Backblaze B2) con verificación, rotación y ping de monitoreo; sale con código ≠ 0 si algo falla. |
| `respaldo/rotar.sh`, `probar-rotacion.sh` | Rotación 7 diarios / 4 semanales / 6 mensuales leyendo solo los nombres de archivo, probada con fechas simuladas. |
| `respaldo/restaurar.sh`, `restaurar-interno.sh` | Restaura en un PostgreSQL **temporal** (o sobre producción con confirmación escrita), con la llave privada solo en ese momento, y verifica Flyway, llaves foráneas y los conteos del manifiesto. |
| `respaldo/planificador.sh` | Ejecuta `respaldar.sh` cada día a las 03:00 hora de México. |

### HU-32 · Despliegue en la nube y distribución de la app (8 pts)

| Pieza | Responsabilidad |
|---|---|
| `backend/Dockerfile`, `web/Dockerfile` (etapa `produccion`) | Imágenes mínimas y sin privilegios; el backend lleva `HEALTHCHECK` y la web se sirve con Caddy. |
| `backend: config/ProduccionProperties`, `ProduccionConfig`, `application-prod.yml` | Perfil `prod`: cada valor sensible sale de una variable de entorno sin valor por defecto y **la aplicación no arranca** si falta una (`@ConfigurationProperties` + `@Validated`). |
| `infra: produccion/docker-compose.prod.yml`, `Caddyfile` | Caddy (HTTPS, encabezados de seguridad, proxy de `/api`), backend, PostgreSQL en una red interna sin puertos publicados y respaldo. |
| `infra: produccion/preparar-servidor.sh` | Prepara un Ubuntu limpio de forma idempotente (usuario de despliegue, SSH sin root ni contraseña, `ufw`, `fail2ban`, Docker oficial). |
| `infra: produccion/desplegar.sh`, `prueba-de-humo.sh` | Respaldo previo, `pull`, `up`, espera de salud, prueba de humo y **reversión** a la versión anterior si algo falla. |
| `.github/workflows/*` | `publicar-imagen` (etiquetas `v*`), `desplegar` (manual y con aprobación) y `e2e`. |
| `mobile: eas.json`, `app.config.js` | Perfil `production` del APK; la compilación **aborta** si la URL de la API no es `https://`. |

### HU-31 · Pruebas de integración y usabilidad (5 pts)

| Pieza | Responsabilidad |
|---|---|
| `infra: e2e/` | Suite de Playwright de 12 pasos contra el stack de producción levantado en local, más 9 pruebas de accesibilidad con axe. |
| `infra: carga/`, `seguridad/` | k6 (50 usuarios, 5 minutos) y OWASP ZAP (baseline de la web y de la API). |
| `infra: usabilidad/` | Escenario por participante, cálculo del SUS con la escala de Bangor y análisis de tareas. |
| `backend: auth/service/impl/CredencialesServiceImpl` + `UsuarioRepository` | Bloqueo `FOR NO KEY UPDATE` de la fila del usuario al iniciar sesión (arreglo del deadlock). |
| `web: shared/components/ui/Modal` | Foco accesible en los modales. |

## 2. Fragmentos de código

### 2.1 Situación de la suscripción · caché con invalidación y cálculo de dominio puro

**Principio:** responsabilidad única y separación entre lógica y acceso a datos (S de SOLID); el cálculo es una función pura que se prueba sin Spring ni base de datos. **Patrón:** caché con invalidación explícita (*cache-aside*).

`nutrisaas-backend/src/main/java/mx/nutrisaas/suscripciones/service/impl/SituacionSuscripcionServiceImpl.java` (líneas 62–66 y 85–93)

```java
    @Override
    @Transactional(readOnly = true)
    public EstadoSuscripcion obtener(Long consultorioId) {
        return cache == null ? calcular(consultorioId) : cache.get(consultorioId, this::calcular);
    }
    // …
    private EstadoSuscripcion calcular(Long consultorioId) {
        Consultorio consultorio = consultorios.obtener(consultorioId);
        LocalDate hoy = LocalDate.now(reloj.withZone(ZoneId.of(consultorio.getZonaHoraria())));
        return CalculadoraSituacion.calcular(
                consultorioId,
                consultorio.getEstado(),
                suscripciones.findByConsultorioIdAndCanceladaEnIsNullOrderByFechaInicioAsc(consultorioId),
                hoy);
    }
```

El servicio solo orquesta (caché, zona horaria, repositorio); la regla vive en `CalculadoraSituacion`:

`nutrisaas-backend/src/main/java/mx/nutrisaas/suscripciones/domain/CalculadoraSituacion.java` (líneas 64–77)

```java
        }
        return porVencer ? SituacionSuscripcion.POR_VENCER : SituacionSuscripcion.AL_CORRIENTE;
    }

    /**
     * Sigue los periodos que empiezan justo donde termina el anterior: un periodo futuro ya pagado y contiguo
     * hace que el consultorio no esté por vencer.
     */
    private static LocalDate ultimoDiaSinServicio(Suscripcion vigente, List<Suscripcion> periodos) {
        LocalDate fin = vigente.getFechaFin();
        Optional<Suscripcion> siguiente = contiguoA(fin, periodos);
        while (siguiente.isPresent()) {
            fin = siguiente.get().getFechaFin();
            siguiente = contiguoA(fin, periodos);
```

### 2.2 Filtro de solo lectura · una regla en un solo lugar

**Patrón:** *filter* de Spring Security (cadena de responsabilidad) y *fail fast*: la escritura de un consultorio vencido se rechaza antes de llegar al controlador, a la base de datos y a cualquier regla de negocio, sin tocar cada endpoint de escritura. **Principio:** abierto/cerrado (O): un endpoint nuevo queda protegido sin cambiar nada.

`nutrisaas-backend/src/main/java/mx/nutrisaas/suscripciones/filtro/SuscripcionFiltro.java` (líneas 63–85)

```java
    private ErrorConCodigoException rechazoPara(HttpServletRequest peticion) {
        Authentication autenticacion = SecurityContextHolder.getContext().getAuthentication();
        if (autenticacion == null
                || !(autenticacion.getPrincipal() instanceof UsuarioAutenticado usuario)
                || !ROL_NUTRIOLOGO.equals(usuario.rol())
                || usuario.consultorioId() == null) {
            return null;
        }
        String ruta = peticion.getRequestURI();
        if (ruta.startsWith(PREFIJO_AUTH)) {
            return null;
        }
        EstadoSuscripcion estado = situaciones.obtener(usuario.consultorioId());
        return switch (estado.situacion()) {
            case SUSPENDIDO -> new ConsultorioSuspendidoException(correoDeSoporte);
            case VENCIDA -> esEscrituraNoExenta(peticion.getMethod(), ruta) ? new SuscripcionVencidaException() : null;
            default -> null;
        };
    }

    private static boolean esEscrituraNoExenta(String metodo, String ruta) {
        return METODOS_DE_ESCRITURA.contains(metodo) && !ruta.startsWith(PREFIJO_SUSCRIPCION);
    }
```

### 2.3 Registrar un pago · cálculo del periodo con bloqueo

**Principio:** coherencia de la transacción y concurrencia protegida en la capa correcta. El periodo nuevo empieza donde termina el último (o **hoy** si ya venció) y dura N meses; el bloqueo del consultorio serializa dos pagos simultáneos. La base de datos lo respalda con una restricción `EXCLUDE` contra periodos traslapados.

`nutrisaas-backend/src/main/java/mx/nutrisaas/suscripciones/service/impl/GestionSuscripcionServiceImpl.java` (líneas 67–82 y 92–93)

```java
    public PeriodoConPago registrarPago(Long consultorioId, RegistroPago datos, Long administradorId) {
        // El bloqueo del consultorio serializa dos pagos simultáneos: sin él, ambos calcularían el mismo inicio.
        Consultorio consultorio = consultorios.bloquear(consultorioId);
        LocalDate hoy = hoyEn(consultorio);
        if (datos.pagadoEl().isAfter(hoy)) {
            throw new SolicitudInvalidaException("La fecha de pago no puede ser futura.");
        }
        PlanSuscripcion plan = planActivo(datos.planId());
        LocalDate ultimoFin = suscripciones.findByConsultorioIdAndCanceladaEnIsNullOrderByFechaInicioAsc(consultorioId).stream()
                .map(Suscripcion::getFechaFin)
                .max(Comparator.naturalOrder())
                .orElse(hoy);
        LocalDate inicio = ultimoFin.isAfter(hoy) ? ultimoFin : hoy;

        Suscripcion periodo = suscripciones.saveAndFlush(Suscripcion.pagada(
                consultorioId, plan, plan.getPrecioMensual(), inicio, inicio.plusMonths(datos.meses())));
    // …
        situaciones.invalidar(consultorioId);
        return new PeriodoConPago(periodo, pago);
```

### 2.4 Prueba ArchUnit del administrador · una regla de seguridad como prueba de arquitectura

**Principio:** el diseño impone la regla (el administrador no ve datos clínicos) en lugar de confiar en que cada consulta esté bien escrita; una prueba falla si alguien añade una dependencia prohibida. **Patrón:** *fitness function* (arquitectura evolutiva).

`nutrisaas-backend/src/test/java/mx/nutrisaas/admin/ArquitecturaAdminTest.java` (líneas 38–47 y 61–67)

```java
    static final ArchRule REGLA_SIN_MODULOS_CLINICOS = noClasses()
            .that()
            .resideInAPackage("mx.nutrisaas.admin..")
            .should()
            .dependOnClassesThat()
            .resideInAnyPackage(MODULOS_CLINICOS)
            .because("el administrador no ve pacientes, expedientes, consultas, planes ni registros");

    @ArchTest
    static final ArchRule el_modulo_admin_no_depende_de_los_modulos_clinicos = REGLA_SIN_MODULOS_CLINICOS;
    // …
    @ArchTest
    static final ArchRule los_controladores_del_administrador_no_usan_repositorios = noClasses()
            .that()
            .resideInAPackage("mx.nutrisaas.admin.controller..")
            .should()
            .dependOnClassesThat()
            .resideInAPackage("..repository..");
```

La misma clase incluye una prueba de la regla (`laReglaDeberiaDetectarUnaDependenciaProhibida`) que comprueba que detecta una violación de verdad.

### 2.5 `respaldar.sh` · fallar de forma ruidosa y no dejar un respaldo «bueno» a medias

**Principio:** *fail fast* y defensa en profundidad. El manifiesto se genera **antes** del volcado (si la base no responde, falla ahí) y `pipefail` evita que un `pg_dump` fallido dentro de la tubería pase como éxito. Este defecto lo encontró el simulacro: una versión anterior terminaba con éxito dejando un archivo vacío de 200 bytes.

`nutrisaas-infra/respaldo/respaldar.sh` (líneas 27–47)

```bash
# 1. Manifiesto PRIMERO (solo versión de Flyway y conteos por tabla, sin datos de pacientes). Si la base no responde,
#    el respaldo falla aquí, antes de producir un archivo vacío que parezca bueno.
rango=$(psql -Atc "select coalesce(max(installed_rank),0) from flyway_schema_history where success") \
  || fallar "no se pudo consultar la base de datos"
[ "${rango:-0}" -gt 0 ] 2>/dev/null || fallar "la base no tiene migraciones de Flyway: ¿es la base correcta?"
tablas=$(psql -Atc "select tablename from pg_tables where schemaname='public' order by 1") \
  || fallar "no se pudieron listar las tablas"
{
  echo "version_flyway=$rango"
  echo "ultima_migracion=$(psql -Atc "select version from flyway_schema_history where success order by installed_rank desc limit 1")"
  for t in $tablas; do
    echo "tabla.$t=$(psql -Atc "select count(*) from \"$t\"")" || exit 1
  done
} > "$tmp/$base.manifiesto.txt" || fallar "no se pudo generar el manifiesto"
[ "$(grep -c '^tabla\.' "$tmp/$base.manifiesto.txt")" -gt 0 ] || fallar "el manifiesto quedó sin tablas"

# 2. Volcado en formato custom, sin pasar nunca el texto plano por el disco: pg_dump | age (con pipefail).
pg_dump -Fc --no-owner --no-acl | age -r "$AGE_LLAVE_PUBLICA" -o "$tmp/$base.dump.age" \
  || fallar "pg_dump o el cifrado fallaron"
# Un volcado real de esta base pesa mucho más que unos cientos de bytes (el cifrado solo añade la cabecera).
[ "$(wc -c < "$tmp/$base.dump.age")" -gt 2048 ] || fallar "el respaldo es sospechosamente pequeño"
```

### 2.6 Workflow `desplegar` · despliegue manual con secretos fuera de la lista de procesos

**Patrón:** *pipeline* de entrega continua con aprobación manual (el *environment* `produccion`). **Principio:** mínimo privilegio: una llave SSH solo de despliegue y credenciales de la prueba de humo por la entrada estándar, para que no queden en la lista de procesos del servidor. La reversión vive en `desplegar.sh`, que se puede probar sin GitHub.

`nutrisaas-infra/.github/workflows/desplegar.yml` (líneas 44–55)

```yaml
      - name: Desplegar (respaldo previo, pull, up, salud, prueba de humo y reversión si falla)
        env:
          DESTINO: ${{ secrets.SSH_USUARIO }}@${{ secrets.SSH_HOST }}
          VERSION: ${{ inputs.version }}
          SMOKE_USUARIO: ${{ secrets.SMOKE_USUARIO }}
          SMOKE_CLAVE: ${{ secrets.SMOKE_CLAVE }}
        run: |
          # Las credenciales de humo viajan por la entrada estándar: no quedan en la lista de procesos del servidor.
          {
            printf 'export SMOKE_USUARIO=%q SMOKE_CLAVE=%q\n' "$SMOKE_USUARIO" "$SMOKE_CLAVE"
            printf 'cd /opt/nutrisaas && chmod +x desplegar.sh prueba-de-humo.sh && ./desplegar.sh %q\n' "$VERSION"
          } | ssh -i ~/.ssh/despliegue -o IdentitiesOnly=yes "$DESTINO" 'bash -s'
```

> **Verificado y no verificado.** `desplegar.sh` (versión buena, versión rota, prueba de humo fallida y reversión) se probó en local con imágenes locales. Este workflow, con su SSH, sus *secrets* y la aprobación, **nunca se ejecutó**: necesita un servidor.

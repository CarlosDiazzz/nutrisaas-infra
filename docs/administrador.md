# El administrador de la plataforma

El **administrador** da de alta, cobra y suspende consultorios desde `/admin`. Es una cuenta de la plataforma, no de un consultorio:

- **No ve datos de pacientes.** Sus pantallas solo muestran el consultorio, su nutriólogo responsable (nombre y correo, para cobrar) y conteos. Una prueba de arquitectura (ArchUnit) impide que su código dependa de los módulos clínicos.
- Inicia sesión en el mismo `/login` que los nutriólogos; la web lo lleva a `/admin` según su rol.
- Un administrador **no** puede abrir las rutas del nutriólogo ni las del paciente (403), y un nutriólogo o un paciente **no** pueden abrir `/api/admin/**` (403).

## Cómo crear el primer administrador

**No hay registro público.** El backend crea el primero al arrancar, solo si no existe ninguno y están definidas tres variables en el `.env` (nunca en Git):

| Variable | Valor |
|---|---|
| `NUTRISAAS_ADMIN_EMAIL` | Correo de la cuenta, por ejemplo `admin@tu-dominio.mx` |
| `NUTRISAAS_ADMIN_PASSWORD` | Contraseña de **14 caracteres o más** |
| `NUTRISAAS_ADMIN_NOMBRE` | Nombre completo: la primera palabra es el nombre y el resto, el apellido (`Plataforma Admin`) |

### En local

1. En `nutrisaas-infra`, edita el `.env` (copia de `.env.example`) y pon las tres variables.
2. Levanta o reinicia el backend:

   ```bash
   docker compose -f docker-compose.yml -f docker-compose.local.yml up -d --force-recreate backend
   ```

3. Comprueba la línea del log (nunca trae la contraseña):

   ```bash
   docker compose logs backend | grep "primer administrador"
   # Se creó el primer administrador (admin@tu-dominio.mx).
   ```

4. Entra en `http://localhost:5173/login` con ese correo y contraseña: la web abre `/admin`.

### Cosas que conviene saber

- **Es idempotente.** Si ya existe un administrador, no hace nada aunque las variables sigan puestas; no se crea un segundo ni se cambia la contraseña del primero.
- **Variables incompletas o contraseña corta:** no se crea nada y el log lo avisa (`faltan NUTRISAAS_ADMIN_EMAIL…` o `debe tener al menos 14 caracteres`); el backend arranca igual.
- **Después de crearlo** puedes borrar `NUTRISAAS_ADMIN_PASSWORD` del `.env`: ya no hace falta.
- **Bloqueo:** igual que con los nutriólogos, 5 intentos fallidos bloquean la cuenta 15 minutos. Cada inicio de sesión queda en la bitácora como `ADMIN_LOGIN`.
- **En producción** los tres valores van solo en el `.env` del servidor (y la contraseña, en un gestor de secretos); nunca en un commit ni en el chat.
- **Olvidaste la contraseña:** no hay recuperación por correo para administradores. Con acceso al servidor, borra la cuenta (`DELETE FROM administradores …; DELETE FROM usuarios …`) y vuelve a arrancar con las tres variables.

## Qué hace el administrador

| Pantalla | Para qué |
|---|---|
| **Panel** (`/admin`) | Consultorios activos (de pago y en prueba), ingreso mensual recurrente, por vencer en 7 días, suspendidos o vencidos, gráfica de consultorios por mes, uso de la plataforma y los que requieren atención |
| **Consultorios** (`/admin/consultorios`) | Lista con búsqueda, filtros de situación y plan, y paginación; el detalle muestra la suscripción, el historial de periodos y los datos del consultorio |
| **Registrar pago** | Crea el periodo siguiente (o desde hoy si está vencido) con el precio del catálogo de ese momento; el monto es editable (descuentos) |
| **Cambiar plan** | Inmediato y sin prorrateo; no deja bajar a un plan menor que los pacientes activos |
| **Suspender / Reactivar** | Suspender exige un motivo, cierra las sesiones del personal y no borra nada; los pacientes siguen usando la app |
| **Planes de suscripción** (`/admin/planes`) | Catálogo: crear, editar y desactivar (nunca el último activo); un precio nuevo no cambia los periodos ya creados |
| **Bitácora de administración** (`/admin/bitacora`) | Quién hizo qué y cuándo (`ADMIN_*` y las solicitudes de cambio de plan), con su detalle |

La API está documentada con springdoc (`/swagger-ui.html`, solo en local).

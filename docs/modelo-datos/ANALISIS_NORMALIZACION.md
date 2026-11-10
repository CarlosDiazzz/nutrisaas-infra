# Modelo de datos de NutriSaaS: análisis de normalización (HU-02)

**Estado:** propuesta para revisión del equipo · **SGBD:** PostgreSQL 16 o superior (producción: 18) · **Migraciones:** Flyway

Este documento explica cómo se llegó al modelo de datos de NutriSaaS. Parte de la información tal como la maneja hoy la clínica y la lleva paso a paso hasta la tercera forma normal (3FN). Después describe las decisiones del modelo físico, cómo se garantizan las propiedades ACID y qué hace que el diseño escale.

Todo lo que aquí se afirma está implementado en `migraciones/` y comprobado con `pruebas/`. Son 41 pruebas de integridad (35 de V1 a V3, 5 de V4 y 1 de V4_1) y una de concurrencia, ejecutadas sobre PostgreSQL 16.

---

## 1. Resumen de decisiones

| # | Decisión | Motivo |
|---|---|---|
| 1 | El **modelo lógico está en 3FN** (también en FNBC). | Elimina redundancia y anomalías de inserción, actualización y borrado. |
| 2 | En el modelo físico, toda tabla de un consultorio lleva `consultorio_id` y se relaciona con **llaves foráneas compuestas**. | Es la única redundancia del esquema y es intencional. La base de datos impide mezclar datos de dos consultorios y permite reglas por consultorio (sección 5). |
| 3 | `usuarios` guarda **solo credenciales**. Los datos de la persona están en `administradores`, `nutriologos` o `pacientes`. | El nombre de un paciente con cuenta ya no se repite en dos tablas. |
| 4 | Ningún dato derivado se almacena: **edad, IMC, % de hidratos, "es plantilla", estado de la suscripción**. | Guardarlos crea dependencias que pueden quedar inconsistentes. |
| 5 | Los empalmes y traslapes se impiden con restricciones **`EXCLUDE`** en la base de datos. | Sin ellas, dos peticiones simultáneas pueden pasar la validación del servicio al mismo tiempo (comprobado en la prueba de concurrencia). |
| 6 | Las citas se validan **por nutriólogo**, no por consultorio. | Dos nutriólogos del mismo consultorio pueden atender a la misma hora. |
| 7 | Nada clínico se borra físicamente: `ON DELETE RESTRICT` y **baja lógica** (`fecha_baja`). | NOM-004-SSA3-2012 exige conservar el expediente al menos 5 años. |
| 8 | Llaves primarias `BIGINT GENERATED ALWAYS AS IDENTITY`. | 8 bytes, índices compactos y rango suficiente. El aislamiento por consultorio impide que un usuario use IDs ajenos. |

---

## 2. Reglas del dominio (de ellas salen las dependencias funcionales)

Las dependencias funcionales no se inventan: salen de las reglas del negocio. Estas son las que se asumieron. **Las marcadas con ⚠ deben confirmarse con el Product Owner.**

1. Un **consultorio** es el inquilino del SaaS. Puede tener **varios nutriólogos** y uno de ellos es el responsable.
2. Un **nutriólogo** pertenece a **un solo consultorio** ⚠.
3. Un **paciente** pertenece a un consultorio y todos los nutriólogos de ese consultorio pueden atenderlo.
4. Una persona puede ser paciente en **dos consultorios distintos** con la **misma cuenta** de la app; en cada consultorio tiene su propio registro y expediente ⚠.
5. Cada paciente tiene **un solo expediente**.
6. Una **cita** es de un paciente con un nutriólogo. **Un nutriólogo no puede tener dos citas vigentes al mismo tiempo**.
7. Una cita puede originar **a lo más una consulta**. También hay consultas sin cita previa.
8. En cada consulta se toma **a lo más una medición antropométrica**.
9. El aporte nutrimental de un equivalente depende del **subgrupo del SMAE**, no del alimento.
10. Un paciente tiene **a lo más un plan de alimentación vigente** en cada fecha. Un plan sin paciente es una **plantilla**.
11. Un consultorio tiene **a lo más una suscripción activa** en cada fecha.

---

## 3. Normalización paso a paso

### 3.1 Punto de partida: la "hoja de consulta" (forma no normalizada)

Hoy la clínica concentra la información de cada paciente en una hoja de Excel y un documento de Word. Escrita como una sola relación, se ve así (los `{ }` marcan grupos que se repiten):

```
HOJA_PACIENTE(
  consultorio, dirección_consultorio, horario ("L-V 9-14, L 16-19"),
  nutrióloga, cédula,
  paciente, fecha_nacimiento, edad, sexo, teléfono, correo, alergias ("lactosa, nuez"),
  antecedentes, nivel_actividad, factor_actividad,
  { fecha_cita, hora_cita, estado_cita },
  { fecha_consulta, peso, talla, IMC, cintura, notas },
  plan: { kcal, %proteínas, %lípidos, %hidratos,
          { tiempo_comida, grupo, subgrupo, kcal_equiv, prot_equiv, ..., equivalentes },
          { día, tiempo_comida, alimento, porción, unidad, equivalentes } }
)
```

Problemas de esta forma:

- **Grupos repetitivos:** citas, consultas, menús.
- **Valores no atómicos:** el horario, las alergias y el nombre completo.
- **Datos derivados:** edad, IMC y % de hidratos.
- **Redundancia:** los datos del consultorio y los valores del SMAE se repiten en cada paciente.

Esto produce las tres anomalías clásicas:

- **De actualización:** si cambia la dirección del consultorio, hay que corregirla en todas las hojas.
- **De inserción:** no se puede registrar un alimento del SMAE si ningún paciente lo tiene en su menú.
- **De borrado:** al borrar al último paciente se pierden los datos del consultorio.

### 3.2 Primera forma normal (1FN): valores atómicos, sin grupos repetitivos

| Problema | Transformación | Tabla resultante |
|---|---|---|
| Citas, consultas y menús se repiten dentro del paciente | Cada grupo pasa a su propia relación con la llave del paciente | `citas`, `consultas`, `menu_alimentos` |
| Horario como texto "L-V 9-14, L 16-19" | Un renglón por día y bloque | `horarios_atencion` |
| Alergias como lista "lactosa, nuez" | Un renglón por sustancia (el sistema las usa para avisos en el menú) | `alergias_paciente` |
| "Apellidos" con dos valores | `primer_apellido` y `segundo_apellido` | `pacientes`, `nutriologos`, `administradores` |
| Nombre completo del nutriólogo junto a la cédula | Atributos separados | `nutriologos` |

**Criterio aplicado a los textos clínicos.** Los campos `antecedentes_patologicos`, `medicamentos` y `habitos_alimentarios` se conservan como texto. Son notas narrativas que el sistema no procesa por partes, así que en este dominio son atómicos. Si en el futuro el sistema necesitara, por ejemplo, revisar interacciones entre medicamentos, `medicamentos` pasaría a su propia tabla, como ocurrió con las alergias.

La `direccion` del consultorio también se conserva como un solo atributo, porque nunca se consulta por colonia o código postal.

### 3.3 Segunda forma normal (2FN): sin dependencias parciales

La 2FN solo puede violarse en relaciones con **llave compuesta**. Después de la 1FN, la distribución de equivalentes quedaría así:

```
DISTRIBUCION(plan_id, tiempo_comida, subgrupo_id, equivalentes,
             nombre_subgrupo, kcal_equiv, prot_equiv, lip_equiv, hc_equiv, nombre_tiempo)
llave: (plan_id, tiempo_comida, subgrupo_id)
```

| Dependencia parcial | Problema | Solución |
|---|---|---|
| `subgrupo_id → nombre_subgrupo, kcal_equiv, prot_equiv, lip_equiv, hc_equiv` | Los valores del SMAE se repiten en cada plan | Tabla `subgrupos_alimento` |
| `tiempo_comida → nombre_tiempo` | El nombre "Colación matutina" se repite | Tabla `tiempos_comida` |

En la tabla final, `distribucion_equivalentes(plan_id, tiempo_comida, subgrupo_id, equivalentes)`, el número de equivalentes depende de **toda** la llave. Lo mismo ocurre con `menu_alimentos(plan_id, dia_semana, tiempo_comida, alimento_id) → equivalentes`.

Se eliminó además la tabla intermedia `plan_comidas` del modelo anterior. No tenía atributos propios, porque su llave era `(plan_id, dia, tiempo)`, así que se integró en la llave de `menu_alimentos`.

### 3.4 Tercera forma normal (3FN): sin dependencias transitivas

Una relación está en 3FN cuando ningún atributo que no es llave depende de otro atributo que tampoco es llave.

| Dependencia transitiva encontrada | Solución |
|---|---|
| `paciente → usuario → nombre` (el nombre del paciente con cuenta estaba en `usuarios` y en `pacientes`) | `usuarios` guarda solo credenciales; el nombre vive en el perfil |
| `consultorio → nutriólogo → cédula` (la cédula estaba en `consultorios`) | La cédula es de la persona: va en `nutriologos` |
| `alimento → subgrupo → kcal, proteínas, lípidos, hidratos` | El aporte se guarda una vez en `subgrupos_alimento` |
| `subgrupo → grupo → nombre del grupo` | Tabla `grupos_alimento` |
| `alimento → unidad → nombre de la unidad` | Catálogo `unidades_medida` |
| `expediente → nivel_actividad → factor_sugerido` | Catálogo `niveles_actividad` |
| `consultorio → estado_suscripcion` duplicaba la información de las suscripciones | El estado se deriva de `suscripciones` (vista `v_suscripcion_vigente`) |

**Dependencias que parecen transitivas pero no lo son:**

- **`suscripciones.precio_mensual`** no depende de `plan_id`. Es el precio **pactado** en ese periodo y se conserva aunque el plan cambie de precio después. Con el tiempo, la dependencia `plan_id → precio` deja de cumplirse.
- **`planes_alimentacion.factor_actividad` y `kcal_objetivo`** no dependen del expediente. Son **decisiones clínicas** que el nutriólogo puede ajustar a mano.
- **`subgrupos_alimento.energia_kcal`** no se deriva de 4·P + 9·L + 4·HC. El SMAE publica la energía redondeada; por ejemplo, Verduras da 4·2 + 4·4 = 24, pero el SMAE indica 25. Por eso se guarda como dato independiente.

### 3.5 Atributos derivados que NO se almacenan

| Dato | Cómo se obtiene |
|---|---|
| Edad del paciente | `fecha_nacimiento` y la fecha actual |
| IMC y su clasificación | `peso_kg / (talla_cm/100)²` de `mediciones` |
| Índice cintura-cadera | `cintura_cm / cadera_cm` |
| % de hidratos de carbono | `100 − proteina_pct − lipidos_pct` |
| ¿El plan es plantilla? | `paciente_id IS NULL` |
| ¿Suscripción vigente o vencida? | Fechas y `cancelada_en` (vista `v_suscripcion_vigente`) |
| ¿Paciente activo? | `fecha_baja IS NULL` |

### 3.6 Dependencias funcionales de cada tabla

| Tabla | Llave(s) candidata(s) | Dependencias no triviales | Forma normal |
|---|---|---|---|
| consultorios | {id} | id → nombre, teléfono, dirección, zona_horaria, estado | FNBC |
| horarios_atencion | {id} | id → consultorio, día, inicio, fin | FNBC |
| usuarios | {id}, {email} | id → email, password_hash, rol, estado de la cuenta | FNBC |
| administradores | {usuario_id} | usuario_id → nombre, apellidos | FNBC |
| nutriologos | {usuario_id}, {cedula_profesional} | usuario_id → consultorio, nombre, apellidos, cédula, especialidad | FNBC |
| refresh_tokens | {id}, {token_hash} | id → usuario, familia, expiración, uso, revocación | FNBC |
| pacientes | {id} | id → consultorio, cuenta, nombre, apellidos, nacimiento, sexo, contacto, baja | FNBC |
| consentimientos_privacidad | {id} | id → paciente, versión del aviso, medio, fechas | FNBC* |
| niveles_actividad | {codigo}, {orden} | codigo → descripción, factor_sugerido | FNBC |
| expedientes | {paciente_id} | paciente_id → antecedentes, medicamentos, hábitos, nivel, objetivo | FNBC* |
| alergias_paciente | {id}, {paciente_id, sustancia} | id → paciente, sustancia, tipo, observaciones | FNBC* |
| citas | {id} | id → paciente, nutriólogo, inicio, fin, estado, motivo, recordatorio | FNBC* |
| consultas | {id}, {cita_id} | id → paciente, nutriólogo, cita, fecha, motivo, notas | FNBC* |
| mediciones | {consulta_id} | consulta_id → peso, talla, cintura, cadera, % de grasa | FNBC* |
| grupos_alimento | {id}, {nombre}, {orden} | id → nombre, orden | FNBC |
| subgrupos_alimento | {id}, {grupo_id, nombre} | id → grupo, nombre, kcal, P, L, HC | FNBC |
| unidades_medida | {id}, {nombre}, {abreviatura} | id → nombre, abreviatura | FNBC |
| alimentos | {id}, {consultorio_id, subgrupo_id, nombre}, {consultorio_id, fuente, fuente_id} | id → subgrupo, nombre, cantidad, unidad, pesos, fuente, nutrientes por 100 g; fuente = SMAE ⇔ consultorio_id nulo | FNBC |
| tiempos_comida | {codigo}, {nombre}, {orden} | codigo → nombre, orden | FNBC |
| planes_alimentacion | {id} | id → paciente, nutriólogo, consulta base, fórmula, factor, kcal, P%, L%, vigencia | FNBC* |
| distribucion_equivalentes | {plan_id, tiempo_comida, subgrupo_id} | llave → equivalentes | FNBC* |
| menu_alimentos | {plan_id, dia_semana, tiempo_comida, alimento_id} | llave → equivalentes | FNBC* |
| invitaciones | {id}, {token_hash} | id → paciente, correo, expiración, aceptación, revocación | FNBC* |
| registros_progreso | {id}, {paciente_id, fecha} | id → paciente, fecha, peso, cintura, notas | FNBC* |
| dispositivos_push | {id}, {expo_push_token} | id → usuario, token, plataforma | FNBC |
| notificaciones | {id} | id → usuario, título, mensaje, lectura | FNBC |
| planes_suscripcion | {id}, {nombre} | id → nombre, precio vigente, límite de pacientes, límite de nutriólogos, activo | FNBC |
| suscripciones | {id} | id → consultorio, plan, prueba, precio pactado, periodo, cancelación | FNBC |
| pagos_suscripcion | {id}, {suscripcion_id} | id → consultorio, periodo, monto, método, referencia, fecha de pago, administrador, notas | FNBC |
| bitacora_accesos | {ocurrido_en, id} | llave → usuario, consultorio, acción, recurso, resultado, IP | FNBC |

\* **Modelo lógico.** En el modelo físico estas tablas agregan `consultorio_id`, que depende de la llave a través del paciente o del plan. Esa es la redundancia controlada que se explica en la siguiente sección.

---

## 4. Del modelo lógico al físico: la llave del consultorio

### 4.1 La única redundancia intencional

En el modelo lógico, `citas` no necesita `consultorio_id`: se obtiene con `cita → paciente → consultorio`. Aun así, el modelo físico lo incluye en **todas las tablas que pertenecen a un consultorio** y lo usa en llaves foráneas compuestas:

```sql
FOREIGN KEY (consultorio_id, paciente_id)   REFERENCES pacientes   (consultorio_id, id),
FOREIGN KEY (consultorio_id, nutriologo_id) REFERENCES nutriologos (consultorio_id, usuario_id)
```

Formalmente es una dependencia transitiva, porque `paciente_id → consultorio_id`. Se acepta por cuatro razones:

1. **No produce anomalías.** La normalización busca evitar que un dato repetido quede inconsistente. Aquí la llave foránea compuesta obliga a que `consultorio_id` sea igual al del paciente; si no coincide, la base de datos rechaza la operación. Las pruebas "cita con un paciente de otro consultorio" y "expediente con un consultorio distinto al del paciente" lo demuestran.
2. **Aislamiento entre consultorios (multi-tenant).** Sin esta columna sería posible crear una cita entre el paciente del consultorio A y el nutriólogo del consultorio B, porque cada llave foránea por separado sería válida. Ninguna restricción declarativa del modelo puramente normalizado puede impedirlo; se necesitaría un trigger.
3. **Consultas por consultorio sin joins.** Todas las consultas de la API filtran por consultorio: "la agenda de mi consultorio", "mis pacientes". Con la columna, el índice `(consultorio_id, …)` las resuelve directamente.
4. **Crecimiento futuro.** La misma columna permitiría activar Row Level Security (sección 7.4) o distribuir los datos por consultorio con una herramienta como Citus, sin rediseñar el esquema.

**Regla para el equipo:** toda tabla nueva que pertenezca a un consultorio lleva `consultorio_id NOT NULL` y se relaciona con sus tablas padre mediante una llave foránea compuesta. Esto no aplica a los catálogos globales (SMAE, tiempos de comida, unidades, niveles de actividad, planes de suscripción) ni a lo que pertenece a una cuenta (`dispositivos_push`, `notificaciones`, `refresh_tokens`).

### 4.2 Generalización y especialización de cuentas

```
usuarios (credenciales, rol)
  ├── administradores (usuario_id, rol GENERATED = 'ADMIN')
  ├── nutriologos     (usuario_id, rol GENERATED = 'NUTRIOLOGO', consultorio_id, ...)
  └── pacientes       (usuario_id, usuario_rol GENERATED = 'PACIENTE', ...)  -- 0..1 cuenta por registro
```

Cada perfil apunta a `usuarios(id, rol)` con una columna generada constante. Así la base de datos impide, por ejemplo, que una cuenta de paciente tenga perfil de nutriólogo; la prueba correspondiente lo verifica.

### 4.3 Relaciones 1:1 con llave primaria compartida

`expedientes.paciente_id` y `mediciones.consulta_id` son a la vez llave primaria y llave foránea. Esto garantiza **exactamente** una fila hija por padre sin una columna `id` extra.

El expediente se separa de `pacientes`, aunque la relación sea 1:1, porque contiene **datos sensibles de salud**: así puede protegerse, auditarse o cifrarse por separado.

---

## 5. Catálogo de restricciones (reglas que garantiza la base de datos)

| Regla de negocio | Restricción | SQLSTATE si se viola |
|---|---|---|
| Correo único y en minúsculas | `UNIQUE (email)` + `CHECK (email = lower(email))` | 23505 / 23514 |
| El perfil corresponde al rol de la cuenta | FK `(usuario_id, rol)` con columna generada | 23503 |
| Un solo nutriólogo responsable por consultorio | Índice único parcial `WHERE es_responsable` | 23505 |
| Bloques de horario sin traslape | `EXCLUDE (consultorio_id =, dia_semana =, rango &&)` | 23P01 |
| Un nutriólogo sin citas empalmadas (excepto canceladas) | `EXCLUDE (nutriologo_id =, tstzrange &&) WHERE estado <> 'CANCELADA'` | 23P01 |
| Paciente, nutriólogo y cita del mismo consultorio | FK compuestas `(consultorio_id, …)` | 23503 |
| La cita de una consulta es del mismo paciente | FK `(cita_id, paciente_id) → citas(id, paciente_id)` | 23503 |
| Una consulta por cita; una medición por consulta | `UNIQUE (cita_id)`; PK compartida | 23505 |
| Un plan vigente por paciente en cada fecha | `EXCLUDE (paciente_id =, daterange &&)` | 23P01 |
| Las plantillas no tienen paciente, consulta ni vigencia | `CHECK` | 23514 |
| Proteínas + lípidos < 100 % | `CHECK` | 23514 |
| Una invitación pendiente por paciente | Índice único parcial | 23505 |
| Un registro de progreso por día | `UNIQUE (paciente_id, fecha)` | 23505 |
| Suscripciones sin traslape | `EXCLUDE (consultorio_id =, daterange &&) WHERE cancelada_en IS NULL` | 23P01 |
| Un pago pertenece a un periodo del mismo consultorio | FK compuesta `(consultorio_id, suscripcion_id) → suscripciones(consultorio_id, id)` | 23503 |
| Un periodo tiene a lo más un pago | `UNIQUE (suscripcion_id)` | 23505 |
| El pago es de un monto positivo y de un método conocido | `CHECK (monto > 0)`, `CHECK (metodo IN (…))` | 23514 |
| Un plan permite al menos un nutriólogo (o ilimitado) | `CHECK (max_nutriologos > 0)`; `NULL` = ilimitado | 23514 |
| No borrar historial clínico | `ON DELETE RESTRICT` (por defecto) | 23503 |

**Mapeo en el backend.** El `GlobalExceptionHandler` traduce estos errores a respuestas HTTP:

- **23505** (duplicado) y **23P01** (empalme) → **409 Conflict**, con un mensaje en español.
- **23514** (dato inválido) → **400 Bad Request**.
- **23503** (llave foránea) → **409 Conflict**.

El servicio valida antes de guardar para dar mensajes claros; la base de datos es la última línea de defensa.

---

## 6. Propiedades ACID

| Propiedad | Cómo se garantiza en NutriSaaS |
|---|---|
| **Atomicidad** | Cada caso de uso es una transacción (`@Transactional` en el servicio). Por ejemplo, el registro crea `consultorios` + `usuarios` + `nutriologos` + consentimiento juntos: si falla un paso, no queda nada a medias (prueba "Atomicidad"). Lo mismo aplica a consulta + medición, paciente + expediente y reenvío de invitación (revocar la anterior + crear la nueva). |
| **Consistencia** | Las reglas de la sección 5 viven en la base de datos, así que se cumplen aunque los datos lleguen por otra vía (scripts, otra aplicación, un error del código). |
| **Aislamiento** | Nivel `READ COMMITTED` (el predeterminado de PostgreSQL). Las condiciones de carrera se cierran con restricciones, no con niveles de aislamiento más costosos: la prueba de concurrencia demuestra que dos transacciones simultáneas no pueden agendar citas empalmadas. Para la rotación del token de renovación se usa `SELECT … FOR UPDATE`, de modo que dos renovaciones del mismo token se serializan y la segunda detecta la reutilización. |
| **Durabilidad** | El WAL de PostgreSQL confirma cada transacción en disco. En producción se agregan respaldos diarios (HU-32) y archivado de WAL para restaurar a un punto en el tiempo (PITR). |

**Envío de correos.** Un correo no puede formar parte de una transacción de la base de datos. El recordatorio hace esto, todo dentro de una transacción:

1. Toma las citas pendientes con `FOR UPDATE SKIP LOCKED`.
2. Envía el correo.
3. Marca `recordatorio_enviado_en`.
4. Confirma la transacción.

Si el envío falla, se revierte y se reintenta en la siguiente ejecución. Esto da una entrega "al menos una vez". Si se necesitara "exactamente una vez", se usaría el patrón *transactional outbox*.

---

## 7. Escalabilidad y rendimiento

### 7.1 Índices según los patrones de acceso

| Consulta de la aplicación | Índice | Plan medido con 100 000 pacientes y 200 consultorios |
|---|---|---|
| Agenda semanal de un consultorio | `ix_citas_agenda (consultorio_id, inicio)` | Index Scan, 0.03 ms |
| Búsqueda de paciente por nombre | `ix_pacientes_nombre_trgm` (GIN, `pg_trgm`) + `(consultorio_id, …)` | Bitmap And de ambos índices, 5 ms |
| Recordatorios de las próximas 24 h | Índice parcial `ix_citas_recordatorio` | Index Scan, 0.05 ms |
| Empalme de citas | Índice GiST de la restricción `citas_sin_empalme` | Lo usa la propia restricción |
| Historial de consultas del paciente | `ix_consultas_historial (paciente_id, fecha DESC)` | Index Scan |

PostgreSQL no crea índices automáticamente para las llaves foráneas. Las que se recorren en consultas frecuentes o que protegen tablas grandes están cubiertas por la llave primaria, por un `UNIQUE` o por un índice explícito; las que apuntan a catálogos pequeños (unidades, planes de suscripción) no lo necesitan.

### 7.2 Tablas que más crecerán

| Tabla | Crecimiento | Estrategia |
|---|---|---|
| `bitacora_accesos` | Muy alto (cada acceso) | Ya está **particionada por mes**. Crear las particiones mensuales con un job o con `pg_partman` y archivar las antiguas. |
| `notificaciones` | Alto | Índice `(usuario_id, created_at DESC)`. Particionar por fecha si supera algunos millones de filas. |
| `registros_progreso`, `citas`, `consultas` | Medio | Índices por paciente y por consultorio. Suficiente para varios millones de filas. |

### 7.3 Escalamiento de la aplicación

- **Sin estado en el backend** (JWT): se pueden levantar varias instancias detrás de un balanceador.
- **`FOR UPDATE SKIP LOCKED`** en la tarea de recordatorios: varias instancias pueden ejecutarla sin enviar dos veces el mismo correo.
- **Pool de conexiones** (HikariCP) dimensionado al número de núcleos del servidor de base de datos, no al de usuarios.
- **Réplicas de lectura** para reportes y estadísticas del administrador (HU-28), sin cargar la base principal.

### 7.4 Endurecimiento recomendado: Row Level Security (Sprint 4)

Como todas las tablas de consultorio tienen `consultorio_id`, PostgreSQL puede aplicar el aislamiento **además** del filtro del código:

```sql
ALTER TABLE pacientes ENABLE ROW LEVEL SECURITY;
CREATE POLICY aislamiento_consultorio ON pacientes
  USING (consultorio_id = current_setting('app.consultorio_id')::bigint);
```

El backend tendría que ejecutar `SET LOCAL app.consultorio_id = …` al inicio de cada transacción y conectarse con un rol sin privilegio `BYPASSRLS`. Se deja para el Sprint 4 porque requiere ajustar las migraciones y las pruebas.

---

## 8. Guía para el mapeo con JPA (Hibernate)

- **Columnas generadas** (`rol` en `nutriologos` y `administradores`, `usuario_rol` en `pacientes`): no se mapean, o se mapean con `@Column(insertable = false, updatable = false)`.
- **Llaves foráneas compuestas:** mapear `consultorioId` como columna `Long` normal, tomada siempre de `TenantContext`. Las relaciones se mapean con `@ManyToOne @JoinColumn(name = "paciente_id")` hacia `pacientes.id`, que es único por sí solo. La base de datos valida la combinación completa.
- **Llave primaria compartida** (`expedientes`, `mediciones`): usar `@Id` + `@MapsId` sobre la relación `@OneToOne`.
- **Llaves naturales compuestas** (`distribucion_equivalentes`, `menu_alimentos`): usar `@EmbeddedId` con una clase `record` o `@IdClass`.
- **Identidad:** `@GeneratedValue(strategy = GenerationType.IDENTITY)`, compatible con `GENERATED ALWAYS AS IDENTITY`.
- **Fechas:** `Instant` para `TIMESTAMPTZ` y `LocalDate` para `DATE`. La conversión a la zona del consultorio se hace al mostrar los datos.
- **`ddl-auto=validate`** en desarrollo y pruebas, para que Hibernate verifique que las entidades coinciden con las migraciones. Nunca usar `update`.

---

## 8.1 V2_2: catálogo global más extensiones por consultorio (Sprint 2, HU-22)

La migración `V2_2__alimentos_importados.sql` convierte `alimentos` en el catálogo global del SMAE **más** los alimentos que cada consultorio importa de bases abiertas (USDA FoodData Central, Open Food Facts) o captura a mano.

- **Por qué `consultorio_id` es nulo en esta tabla.** El SMAE es un catálogo compartido por todos los consultorios y no tiene dueño; duplicarlo por consultorio sería redundancia. Los alimentos importados o propios sí pertenecen a un consultorio. Una sola tabla con `consultorio_id` nulo evita dos tablas con la misma forma. Es la excepción a la regla de la sección 4 (toda tabla de un consultorio lleva `consultorio_id NOT NULL`): aquí la llave nula significa «global».
- **Dependencia funcional nueva.** `fuente = 'SMAE' ⇔ consultorio_id IS NULL` (restricción `alimentos_global_solo_smae`): el ámbito del alimento queda determinado por su fuente. Además, `(consultorio_id, fuente, fuente_id)` identifica un alimento externo dentro de un consultorio (un consultorio no lo importa dos veces) y `fuente_id` es obligatorio para lo importado.
- **Los nutrientes por 100 g no son datos derivados.** `energia_kcal_100g`, `proteina_g_100g`, `lipidos_g_100g` y `hidratos_g_100g` son atributos del alimento tal como los publica la fuente. Los gramos del equivalente sí se calculan al importar, pero se guardan como `cantidad` y `unidad` (decisión clínica del nutriólogo, ajustable).
- **Unicidad.** `UNIQUE NULLS NOT DISTINCT (consultorio_id, subgrupo_id, nombre)` reemplaza a `UNIQUE (subgrupo_id, nombre)`; con `NULLS NOT DISTINCT` dos alimentos globales con el mismo nombre también chocan. El índice de la fuente es **parcial** (`WHERE fuente_id IS NOT NULL`): los alimentos del SMAE y los propios no tienen `fuente_id` y, sin el filtro, todos los globales colisionarían entre sí.
- **Aislamiento.** `menu_alimentos.alimento_id` referencia `alimentos(id)` sin consultorio, así que la base por sí sola no impide que un menú use un alimento de otro consultorio. El servicio valida que el alimento sea global o del consultorio del JWT (404 en otro caso).

## 8.2 V4: operación de suscripciones (Sprint 4, HU-29 y HU-30)

La migración `V4__operacion_suscripciones.sql` no cambia lo que V3 dejó (`planes_suscripcion` y `suscripciones`): lo pone en uso y agrega lo que faltaba para operarlo.

- **Por qué `pagos_suscripcion` es una tabla aparte y no columnas de `suscripciones`.** Un periodo puede existir sin pago (la prueba gratuita, o un periodo creado por un cambio de plan) y un pago tiene datos propios que no dependen del periodo: monto cobrado, método, referencia, fecha en que se pagó y quién lo registró. Meterlos en `suscripciones` dejaría columnas nulas en la mitad de las filas y mezclaría dos hechos distintos (el periodo de servicio y el cobro). La relación es de 1 pago a 1 periodo (`UNIQUE (suscripcion_id)`), pero conserva su identidad.
- **El pago y el periodo son del mismo consultorio por construcción.** `suscripciones` gana `UNIQUE (consultorio_id, id)` como destino de la llave foránea compuesta `(consultorio_id, suscripcion_id)`, la misma técnica de la sección 4: la base impide registrar el pago de un consultorio contra el periodo de otro.
- **El monto no se deriva del precio del plan.** `pagos_suscripcion.monto` es lo que realmente se cobró (puede llevar un descuento) y `suscripciones.precio_mensual` el precio pactado del periodo; ninguno es `precio × meses` guardado, y ninguno depende de `planes_suscripcion.precio_mensual` del momento.
- **La situación NO se guarda.** `AL_CORRIENTE`, `PRUEBA`, `PRUEBA_POR_VENCER`, `POR_VENCER`, `VENCIDA` y `SUSPENDIDO` se calculan con las fechas de los periodos, `consultorios.estado` y la fecha de hoy **en la zona horaria del consultorio**. Guardarla repetiría el error que la sección 3.4 evita (un dato derivado que se desfasa cada medianoche) y obligaría a una tarea que lo actualice. Por la misma razón, el código **no usa** `v_suscripcion_vigente`: esa vista usa `current_date` del servidor, no la zona del consultorio; se conserva solo para consultas manuales.
- **Fechas.** `daterange(fecha_inicio, fecha_fin)` es `[inicio, fin)`: `fecha_fin` es el primer día **sin** servicio, igual que el `EXCLUDE` de V3. La interfaz muestra `fecha_fin − 1 día` con el nombre «vence».
- **Planes sembrados.** Básico ($299, 30 pacientes, 1 nutriólogo), Profesional ($499, 150, 3) y Clínica ($899, sin límites). `NULL` en un límite significa ilimitado.
- **Prueba para los consultorios existentes.** Los que no tienen ningún periodo reciben 30 días del plan Profesional. Los consultorios nuevos la reciben del código de registro, en la misma transacción.
- **Sin tabla de solicitudes de cambio de plan.** El nutriólogo la solicita por correo al administrador y queda en la bitácora; el administrador la aplica desde su panel.

## 8.3 V4_1: detalle de la bitácora de administración (Sprint 4, HU-29)

La bitácora de administración debe decir **qué** se hizo: el motivo de una suspensión («Falta de pago»), el plan de un cambio («Profesional → Clínica») o el cobro registrado. `bitacora_accesos` solo tenía `recurso` (40 caracteres) y `recurso_id`, que alcanzan para decir *sobre qué* pero no *qué*. `V4_1__bitacora_detalle.sql` agrega una columna opcional:

- **`detalle VARCHAR(255)`**, nula por defecto: las acciones que no la necesitan (un inicio de sesión, una consulta) no la llenan y las filas anteriores no cambian. Es la única migración del Sprint 4 después de V4.
- **Por qué una columna y no una tabla aparte.** El detalle depende solo de la fila de la bitácora (una descripción por evento): no hay una dependencia nueva que normalizar. Una tabla de detalles agregaría una unión sin ganar nada.
- **Sin datos personales.** Las reglas de la sección 1.5 de `CONVENCIONES.md` siguen vigentes: el detalle describe operaciones de la plataforma (planes, montos, motivos), nunca nombres, correos ni datos clínicos de pacientes. Una prueba serializa todas las respuestas de `/api/admin/**` y comprueba que no aparecen.
- La tabla está particionada por `ocurrido_en`; agregar una columna nula es una operación de metadatos y se propaga a las particiones.

---

## 9. Cambios respecto al modelo del Capítulo IV del documento

| Antes | Ahora | Por qué |
|---|---|---|
| `usuarios` con nombre, apellidos y `consultorio_id` | Solo credenciales; los datos personales van en el perfil | Redundancia de nombre (3FN) |
| `nutriologos` sin nombre ni consultorio | Con `consultorio_id`, nombre, apellidos y `es_responsable` | Especialización completa |
| `apellidos` en un campo | `primer_apellido` y `segundo_apellido` | Atomicidad (1FN) |
| Empalme de citas por consultorio | Por nutriólogo (`citas.nutriologo_id`) | Varios nutriólogos por consultorio |
| `consultas` sin nutriólogo | `consultas.nutriologo_id` | Saber quién atendió |
| `expedientes.id` + `paciente_id` único | `paciente_id` como llave primaria compartida | 1:1 más simple |
| `expedientes.alergias_intolerancias` (texto) | Tabla `alergias_paciente` | Dato multivaluado (1FN) |
| `actividad_fisica` con 5 valores fijos | Catálogo `niveles_actividad` con factor sugerido (FAO/OMS/UNU) | El factor depende del nivel (3FN) |
| `grupos_alimento` con los valores nutrimentales | `grupos_alimento` + `subgrupos_alimento` | El aporte depende del subgrupo (3FN) |
| `alimentos_smae.unidad` (texto) | Catálogo `unidades_medida` | Dependencia transitiva |
| `planes_alimentacion.es_plantilla` y `hidratos_pct` | Eliminados (se derivan) | Datos derivados |
| `plan_comidas` + `plan_comida_alimentos` | `menu_alimentos` con llave natural | La tabla intermedia no tenía atributos |
| `suscripciones.estado` con VENCIDA | `cancelada_en` + vista de vigencia | Estado derivado de las fechas |
| `activo` en pacientes | `fecha_baja` | Conserva cuándo ocurrió la baja |
| No existían | `consentimientos_privacidad`, `bitacora_accesos`, `administradores` | LFPDPPP 2025 y NOM-024 |

Estos cambios se deben reflejar en el diagrama E-R, el diagrama relacional y el diccionario de datos del Capítulo IV.

---

## 10. Archivos de este paquete

| Archivo | Contenido |
|---|---|
| `migraciones/V1__nucleo_consultorio_pacientes_agenda.sql` | Sprint 1: consultorios, cuentas, pacientes, expediente, agenda y bitácora |
| `migraciones/V2__modulo_nutricional.sql` | Sprint 2: catálogo SMAE, planes y menús |
| `migraciones/V3__app_paciente_y_suscripciones.sql` | Sprints 3 y 4: invitaciones, progreso, notificaciones y suscripciones |
| `migraciones/V4__operacion_suscripciones.sql` | Sprint 4: límites de los planes, pagos de suscripción y prueba para los consultorios existentes |
| `migraciones/V4_1__bitacora_detalle.sql` | Sprint 4: detalle opcional de la bitácora de administración |
| `modelo.dbml` | Modelo completo para pegar en dbdiagram.io (generado desde la base migrada) |
| `diagramas/relacional_v*.png` | Diagramas relacionales por módulo |
| `pruebas/` | Pruebas de integridad y de concurrencia |
| `herramientas/` | Scripts que regeneran `modelo.dbml` y los diagramas desde la base |

## 11. Cómo verificar el modelo

```bash
# Con PostgreSQL local (o el contenedor de nutrisaas-infra)
PGHOST=localhost PGUSER=postgres ./pruebas/ejecutar_pruebas.sh
```

El script hace lo siguiente:

1. Crea una base limpia.
2. Aplica V1 a V4_1 (con V2_2, V2_3 y V3_1).
3. Ejecuta las **35 pruebas de integridad**: cada regla de la sección 5 se intenta violar y debe fallar con el SQLSTATE esperado.
4. Ejecuta la **prueba de concurrencia**: dos transacciones simultáneas intentan citas empalmadas y solo una se confirma.

## 12. Preguntas abiertas para el equipo

1. ¿Un nutriólogo puede trabajar en **más de un consultorio**? Si es así, `nutriologos.consultorio_id` pasa a una tabla de membresías.
2. ¿Un paciente que va a dos consultorios usa **la misma cuenta** de la app? El modelo actual lo permite.
3. ¿Los factores de actividad sugeridos (valores medios FAO/OMS/UNU: 1.55, 1.85 y 2.20) son los que usa la clínica, o prefiere los multiplicadores clásicos de Harris-Benedict (1.2 a 1.9)?
4. ¿Se requiere guardar la **historia de cambios** del expediente (quién cambió qué)? Si es así, se agrega una tabla de auditoría por fila.
5. ¿El catálogo SMAE se cargará completo? Antes hay que revisar los derechos de uso con la editorial (Fomento de Nutrición y Salud).

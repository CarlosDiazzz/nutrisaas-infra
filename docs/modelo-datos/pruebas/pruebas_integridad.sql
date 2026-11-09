-- =====================================================================
-- Pruebas de integridad del modelo de datos de NutriSaaS
-- Ejecutar sobre una base recién migrada (V1, V2 y V3):
--   psql -v ON_ERROR_STOP=1 -f pruebas_integridad.sql
-- Cada prueba negativa debe fallar con el SQLSTATE esperado; si no falla,
-- el script se detiene con un error.
-- =====================================================================
\set QUIET on
\o /dev/null
BEGIN;

CREATE FUNCTION pg_temp.espera_error(sentencia text, sqlstate_esperado text, descripcion text)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE sentencia;
  RAISE EXCEPTION 'FALLÓ (no hubo error): %', descripcion;
EXCEPTION WHEN OTHERS THEN
  IF SQLSTATE = sqlstate_esperado THEN
    RAISE NOTICE 'OK  %', descripcion;
  ELSIF SQLERRM LIKE 'FALLÓ%' THEN
    RAISE;
  ELSE
    RAISE EXCEPTION 'FALLÓ: % — se esperaba % y se obtuvo % (%)', descripcion, sqlstate_esperado, SQLSTATE, SQLERRM;
  END IF;
END;
$$;

-- ---------------------------------------------------------------------
-- Datos válidos: dos consultorios (A = 1, B = 2)
-- ---------------------------------------------------------------------
INSERT INTO consultorios (nombre) VALUES ('NutriSalud'), ('Otro consultorio');

INSERT INTO usuarios (email, password_hash, rol) VALUES
  ('admin@nutrisaas.mx', '{argon2}x', 'ADMIN'),             -- 1
  ('laura@nutrisalud.mx', '{argon2}x', 'NUTRIOLOGO'),       -- 2  (A)
  ('pedro@otro.mx', '{argon2}x', 'NUTRIOLOGO'),             -- 3  (B)
  ('ana@correo.com', '{argon2}x', 'PACIENTE'),              -- 4
  ('marco@nutrisalud.mx', '{argon2}x', 'NUTRIOLOGO');       -- 5  (A)

INSERT INTO administradores (usuario_id, nombre, primer_apellido) VALUES (1, 'Admin', 'Plataforma');
INSERT INTO nutriologos (usuario_id, consultorio_id, nombre, primer_apellido, cedula_profesional, es_responsable) VALUES
  (2, 1, 'Laura', 'Méndez', '12345678', true),
  (3, 2, 'Pedro', 'Ruiz', '87654321', true),
  (5, 1, 'Marco', 'Santos', NULL, false);

INSERT INTO horarios_atencion (consultorio_id, dia_semana, hora_inicio, hora_fin) VALUES
  (1, 1, '09:00', '14:00'), (1, 1, '16:00', '19:00');

INSERT INTO pacientes (consultorio_id, usuario_id, nombre, primer_apellido, segundo_apellido, fecha_nacimiento, sexo, email_contacto) VALUES
  (1, 4,    'Ana',   'López', 'Ruiz', '1995-03-14', 'F', 'ana@correo.com'),   -- 1 (A)
  (2, NULL, 'Jorge', 'Cruz',  NULL,   '1984-06-12', 'M', NULL),               -- 2 (B)
  (2, 4,    'Ana',   'López', 'Ruiz', '1995-03-14', 'F', NULL);               -- 3 (B): misma cuenta en otro consultorio

INSERT INTO expedientes (paciente_id, consultorio_id, nivel_actividad, objetivo) VALUES (1, 1, 'SEDENTARIO', 'Reducir 5 kg');
INSERT INTO alergias_paciente (consultorio_id, paciente_id, sustancia, tipo) VALUES (1, 1, 'Lactosa', 'INTOLERANCIA');
INSERT INTO consentimientos_privacidad (consultorio_id, paciente_id, version_aviso, medio) VALUES (1, 1, '2027-01', 'DIGITAL');

INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES
  (1, 1, 2, '2027-02-16 16:00Z', '2027-02-16 16:45Z');                      -- 1
-- Otro nutriólogo del mismo consultorio SÍ puede atender a la misma hora
INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES
  (1, 1, 5, '2027-02-16 16:00Z', '2027-02-16 16:45Z');                      -- 2

INSERT INTO consultas (consultorio_id, paciente_id, nutriologo_id, cita_id, motivo) VALUES (1, 1, 2, 1, 'Primera consulta');  -- 1
INSERT INTO mediciones (consulta_id, consultorio_id, peso_kg, talla_cm, cintura_cm) VALUES (1, 1, 68.50, 162.0, 80.0);
INSERT INTO refresh_tokens (usuario_id, familia, token_hash, expira_en)
  VALUES (2, gen_random_uuid(), repeat('a', 64), now() + interval '7 days');
INSERT INTO bitacora_accesos (usuario_id, consultorio_id, accion, resultado) VALUES (2, 1, 'LOGIN', 'EXITO');

\echo '--- Núcleo (V1) ---'
SELECT pg_temp.espera_error($$INSERT INTO usuarios (email, password_hash, rol) VALUES ('LAURA@nutrisalud.mx', 'x', 'NUTRIOLOGO')$$, '23514', 'el correo se guarda en minúsculas');
SELECT pg_temp.espera_error($$INSERT INTO usuarios (email, password_hash, rol) VALUES ('laura@nutrisalud.mx', 'x', 'NUTRIOLOGO')$$, '23505', 'correo de acceso duplicado');
SELECT pg_temp.espera_error($$INSERT INTO nutriologos (usuario_id, consultorio_id, nombre, primer_apellido) VALUES (4, 1, 'X', 'Y')$$, '23503', 'una cuenta PACIENTE no puede tener perfil de nutriólogo');
SELECT pg_temp.espera_error($$INSERT INTO pacientes (consultorio_id, usuario_id, nombre, primer_apellido, fecha_nacimiento, sexo) VALUES (1, 2, 'X', 'Y', '2000-01-01', 'F')$$, '23503', 'una cuenta NUTRIOLOGO no puede ligarse a un paciente');
SELECT pg_temp.espera_error($$INSERT INTO pacientes (consultorio_id, usuario_id, nombre, primer_apellido, fecha_nacimiento, sexo) VALUES (1, 4, 'Ana', 'López', '1995-03-14', 'F')$$, '23505', 'la misma cuenta dos veces en el mismo consultorio');
SELECT pg_temp.espera_error($$UPDATE nutriologos SET es_responsable = true WHERE usuario_id = 5$$, '23505', 'dos nutriólogos responsables en un consultorio');
SELECT pg_temp.espera_error($$INSERT INTO horarios_atencion (consultorio_id, dia_semana, hora_inicio, hora_fin) VALUES (1, 1, '13:00', '15:00')$$, '23P01', 'bloques de horario traslapados');
SELECT pg_temp.espera_error($$INSERT INTO horarios_atencion (consultorio_id, dia_semana, hora_inicio, hora_fin) VALUES (1, 8, '09:00', '10:00')$$, '23514', 'día de la semana inválido');
SELECT pg_temp.espera_error($$INSERT INTO expedientes (paciente_id, consultorio_id) VALUES (1, 1)$$, '23505', 'dos expedientes para un paciente');
SELECT pg_temp.espera_error($$INSERT INTO expedientes (paciente_id, consultorio_id) VALUES (2, 1)$$, '23503', 'expediente con un consultorio distinto al del paciente');
SELECT pg_temp.espera_error($$INSERT INTO pacientes (consultorio_id, nombre, primer_apellido, fecha_nacimiento, sexo, telefono) VALUES (1, 'X', 'Y', '2000-01-01', 'F', '95123')$$, '23514', 'teléfono de menos de 10 dígitos');
SELECT pg_temp.espera_error($$INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES (1, 1, 2, '2027-02-16 16:15Z', '2027-02-16 17:00Z')$$, '23P01', 'cita empalmada para el mismo nutriólogo');
SELECT pg_temp.espera_error($$INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES (1, 2, 2, '2027-02-17 16:00Z', '2027-02-17 16:45Z')$$, '23503', 'cita con un paciente de otro consultorio');
SELECT pg_temp.espera_error($$INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES (1, 1, 3, '2027-02-17 16:00Z', '2027-02-17 16:45Z')$$, '23503', 'cita con un nutriólogo de otro consultorio');
SELECT pg_temp.espera_error($$INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES (1, 1, 2, '2027-02-17 17:00Z', '2027-02-17 16:00Z')$$, '23514', 'cita que termina antes de empezar');
SELECT pg_temp.espera_error($$INSERT INTO consultas (consultorio_id, paciente_id, nutriologo_id, cita_id) VALUES (2, 3, 3, 2)$$, '23503', 'consulta ligada a la cita de otro paciente');
SELECT pg_temp.espera_error($$INSERT INTO consultas (consultorio_id, paciente_id, nutriologo_id, cita_id) VALUES (1, 1, 2, 1)$$, '23505', 'dos consultas para la misma cita');
SELECT pg_temp.espera_error($$INSERT INTO mediciones (consulta_id, consultorio_id, peso_kg, talla_cm) VALUES (1, 1, 70, 160)$$, '23505', 'dos mediciones para la misma consulta');
SELECT pg_temp.espera_error($$DELETE FROM pacientes WHERE id = 1$$, '23503', 'no se puede borrar físicamente un paciente con historial');

-- Una cita cancelada libera el horario
UPDATE citas SET estado = 'CANCELADA' WHERE id = 1;
INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin) VALUES (1, 1, 2, '2027-02-16 16:15Z', '2027-02-16 17:00Z');
\echo 'OK  una cita cancelada libera el horario'

-- El IMC se calcula, no se almacena
SELECT round(peso_kg / (talla_cm / 100) ^ 2, 1) AS imc FROM mediciones WHERE consulta_id = 1 \gset
\echo 'OK  IMC calculado:' :imc

\echo '--- Módulo nutricional (V2) ---'
INSERT INTO alimentos (subgrupo_id, nombre, cantidad, unidad_id)
  SELECT s.id, 'Tortilla de maíz', 1, u.id FROM subgrupos_alimento s, unidades_medida u
  WHERE s.nombre = 'Cereales sin grasa' AND u.nombre = 'pieza';
INSERT INTO planes_alimentacion (consultorio_id, paciente_id, nutriologo_id, consulta_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct, vigente_desde)
  VALUES (1, 1, 2, 1, 'Plan febrero', 'MIFFLIN_ST_JEOR', 1.55, 1600, 20, 30, '2027-02-16');                    -- 1
INSERT INTO planes_alimentacion (consultorio_id, nutriologo_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct)
  VALUES (1, 2, 'Plantilla 1800 kcal', 'MIFFLIN_ST_JEOR', 1.55, 1800, 20, 30);                                    -- 2 (plantilla)
INSERT INTO distribucion_equivalentes (consultorio_id, plan_id, tiempo_comida, subgrupo_id, equivalentes)
  SELECT 1, 1, 'DESAYUNO', id, 2 FROM subgrupos_alimento WHERE nombre = 'Cereales sin grasa';
INSERT INTO menu_alimentos (consultorio_id, plan_id, dia_semana, tiempo_comida, alimento_id, equivalentes) VALUES (1, 1, 1, 'DESAYUNO', 1, 2);

SELECT pg_temp.espera_error($$INSERT INTO planes_alimentacion (consultorio_id, paciente_id, nutriologo_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct, vigente_desde) VALUES (1, 1, 2, 'Plan marzo', 'MIFFLIN_ST_JEOR', 1.55, 1500, 20, 30, '2027-03-01')$$, '23P01', 'dos planes vigentes al mismo tiempo para un paciente');
SELECT pg_temp.espera_error($$INSERT INTO planes_alimentacion (consultorio_id, paciente_id, nutriologo_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct) VALUES (1, 1, 2, 'X', 'MIFFLIN_ST_JEOR', 1.55, 1500, 60, 40)$$, '23514', 'proteínas + lípidos no pueden sumar 100% o más');
SELECT pg_temp.espera_error($$INSERT INTO planes_alimentacion (consultorio_id, nutriologo_id, consulta_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct) VALUES (1, 2, 1, 'X', 'MIFFLIN_ST_JEOR', 1.55, 1500, 20, 30)$$, '23514', 'una plantilla no puede tener consulta base');
SELECT pg_temp.espera_error($$INSERT INTO planes_alimentacion (consultorio_id, paciente_id, nutriologo_id, nombre, formula_geb, factor_actividad, kcal_objetivo, proteina_pct, lipidos_pct) VALUES (2, 1, 3, 'X', 'MIFFLIN_ST_JEOR', 1.55, 1500, 20, 30)$$, '23503', 'plan con paciente de otro consultorio');
SELECT pg_temp.espera_error($$INSERT INTO distribucion_equivalentes (consultorio_id, plan_id, tiempo_comida, subgrupo_id, equivalentes) VALUES (2, 1, 'COMIDA', 1, 1)$$, '23503', 'distribución con consultorio distinto al del plan');
SELECT pg_temp.espera_error($$INSERT INTO menu_alimentos (consultorio_id, plan_id, dia_semana, tiempo_comida, alimento_id, equivalentes) VALUES (1, 1, 1, 'DESAYUNO', 1, 1)$$, '23505', 'el mismo alimento dos veces en el mismo tiempo de comida');
SELECT pg_temp.espera_error($$INSERT INTO menu_alimentos (consultorio_id, plan_id, dia_semana, tiempo_comida, alimento_id, equivalentes) VALUES (1, 1, 2, 'BRUNCH', 1, 1)$$, '23503', 'tiempo de comida inexistente');

-- Hidratos derivados: 100 − 20 − 30 = 50%
SELECT 100 - proteina_pct - lipidos_pct AS hidratos_pct FROM planes_alimentacion WHERE id = 1 \gset
\echo 'OK  hidratos calculados:' :hidratos_pct '%'

\echo '--- App del paciente y suscripciones (V3) ---'
INSERT INTO invitaciones (consultorio_id, paciente_id, email, token_hash, expira_en) VALUES (1, 1, 'ana@correo.com', repeat('b', 64), now() + interval '3 days');
SELECT pg_temp.espera_error($$INSERT INTO invitaciones (consultorio_id, paciente_id, email, token_hash, expira_en) VALUES (1, 1, 'ana@correo.com', repeat('c', 64), now() + interval '3 days')$$, '23505', 'dos invitaciones pendientes para un paciente');
INSERT INTO registros_progreso (consultorio_id, paciente_id, fecha, peso_kg) VALUES (1, 1, '2027-02-20', 68.0);
SELECT pg_temp.espera_error($$INSERT INTO registros_progreso (consultorio_id, paciente_id, fecha, peso_kg) VALUES (1, 1, '2027-02-20', 67.5)$$, '23505', 'dos registros de progreso el mismo día');
-- El plan Básico (id 1) lo siembra V4.
INSERT INTO suscripciones (consultorio_id, plan_id, es_prueba, precio_mensual, fecha_inicio, fecha_fin) VALUES (1, 1, true, 0, '2027-01-25', '2027-02-24');
SELECT pg_temp.espera_error($$INSERT INTO suscripciones (consultorio_id, plan_id, precio_mensual, fecha_inicio, fecha_fin) VALUES (1, 1, 299, '2027-02-20', '2027-03-20')$$, '23P01', 'periodos de suscripción traslapados');
INSERT INTO suscripciones (consultorio_id, plan_id, precio_mensual, fecha_inicio, fecha_fin) VALUES (1, 1, 299, '2027-02-24', '2027-03-24');
\echo 'OK  periodos consecutivos permitidos'

\echo '--- Operación de suscripciones (V4) ---'
SELECT count(*) = 3 AS tres_planes FROM planes_suscripcion WHERE nombre IN ('Básico', 'Profesional', 'Clínica') AND activo \gset
\if :tres_planes
  \echo 'OK  V4 sembró los planes Básico, Profesional y Clínica'
\else
  \echo 'FALLÓ: faltan planes sembrados por V4'
  SELECT 1/0;
\endif
INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, referencia, pagado_el, registrado_por)
  SELECT 1, id, 299, 'TRANSFERENCIA', 'SPEI 8827331', '2027-02-24', 1 FROM suscripciones WHERE consultorio_id = 1 AND fecha_inicio = '2027-02-24';
\echo 'OK  un pago ligado a su periodo'
SELECT pg_temp.espera_error($$INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, pagado_el, registrado_por) SELECT 1, id, 299, 'DEPOSITO', '2027-02-25', 1 FROM suscripciones WHERE consultorio_id = 1 AND fecha_inicio = '2027-02-24'$$, '23505', 'dos pagos para el mismo periodo');
SELECT pg_temp.espera_error($$INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, pagado_el, registrado_por) SELECT 2, id, 299, 'DEPOSITO', '2027-02-25', 1 FROM suscripciones WHERE consultorio_id = 1 AND fecha_inicio = '2027-01-25'$$, '23503', 'pago con un periodo de otro consultorio');
SELECT pg_temp.espera_error($$INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, pagado_el, registrado_por) SELECT 1, id, 0, 'EFECTIVO', '2027-02-25', 1 FROM suscripciones WHERE consultorio_id = 1 AND fecha_inicio = '2027-01-25'$$, '23514', 'pago con monto cero');
SELECT pg_temp.espera_error($$INSERT INTO pagos_suscripcion (consultorio_id, suscripcion_id, monto, metodo, pagado_el, registrado_por) SELECT 1, id, 299, 'BITCOIN', '2027-02-25', 1 FROM suscripciones WHERE consultorio_id = 1 AND fecha_inicio = '2027-01-25'$$, '23514', 'pago con un método inválido');
SELECT pg_temp.espera_error($$INSERT INTO planes_suscripcion (nombre, precio_mensual, max_nutriologos) VALUES ('Con cero nutriólogos', 100, 0)$$, '23514', 'un plan con cero nutriólogos permitidos');

SELECT pg_temp.espera_error($$INSERT INTO bitacora_accesos (accion, resultado, detalle) VALUES ('ADMIN_SUSPENDER', 'EXITO', repeat('x', 256))$$, '22001', 'un detalle de bitácora de más de 255 caracteres');
INSERT INTO bitacora_accesos (accion, resultado, detalle) VALUES ('ADMIN_SUSPENDER', 'EXITO', 'Falta de pago');
\echo 'OK  la bitácora guarda el motivo en su detalle opcional'

\echo '--- Atomicidad (A de ACID) ---'
-- Si un paso del registro falla, no queda nada a medias
SAVEPOINT antes_registro;
DO $$
BEGIN
  INSERT INTO consultorios (nombre) VALUES ('Consultorio a medias');
  INSERT INTO usuarios (email, password_hash, rol) VALUES ('laura@nutrisalud.mx', 'x', 'NUTRIOLOGO');  -- correo duplicado
EXCEPTION WHEN unique_violation THEN
  RAISE NOTICE 'OK  el registro falló y se revierte completo';
END $$;
SELECT count(*) AS consultorios_a_medias FROM consultorios WHERE nombre = 'Consultorio a medias' \gset
\if :consultorios_a_medias
  \echo 'FALLÓ: quedó un consultorio sin cuenta'
  SELECT 1/0;
\else
  \echo 'OK  no quedó ningún consultorio sin cuenta'
\endif

ROLLBACK;
\echo '=== TODAS LAS PRUEBAS PASARON ==='

#!/usr/bin/env bash
# Prueba de aislamiento (I de ACID): dos nutriólogos-recepción intentan agendar
# al mismo tiempo dos citas empalmadas para el mismo nutriólogo.
# La validación del servicio no lo detecta (ninguna transacción ve la cita de la otra),
# pero la restricción EXCLUDE de PostgreSQL sí: una se confirma y la otra falla.
# Uso: PSQL="psql -h localhost -U nutrisaas -d nutrisaas" ./prueba_concurrencia.sh
set -euo pipefail
PSQL=${PSQL:-psql}

$PSQL -q -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO consultorios (nombre) VALUES ('Prueba concurrencia');
INSERT INTO usuarios (email, password_hash, rol) VALUES ('concurrencia@prueba.mx', 'x', 'NUTRIOLOGO');
INSERT INTO nutriologos (usuario_id, consultorio_id, nombre, primer_apellido)
  SELECT u.id, c.id, 'N', 'C' FROM usuarios u, consultorios c
  WHERE u.email = 'concurrencia@prueba.mx' AND c.nombre = 'Prueba concurrencia';
INSERT INTO pacientes (consultorio_id, nombre, primer_apellido, fecha_nacimiento, sexo)
  SELECT id, 'P', 'C', '2000-01-01', 'F' FROM consultorios WHERE nombre = 'Prueba concurrencia';
SQL

CITA="INSERT INTO citas (consultorio_id, paciente_id, nutriologo_id, inicio, fin)
      SELECT p.consultorio_id, p.id, n.usuario_id, '2030-01-07 16:00Z', '2030-01-07 16:45Z'
      FROM pacientes p JOIN nutriologos n ON n.consultorio_id = p.consultorio_id
      JOIN consultorios c ON c.id = p.consultorio_id WHERE c.nombre = 'Prueba concurrencia';"

# Transacción 1: inserta y espera 2 s antes de confirmar
( $PSQL -q -c "BEGIN; $CITA SELECT pg_sleep(2); COMMIT;" >/dev/null && echo "T1: cita confirmada" ) &
sleep 0.5
# Transacción 2: inserta la misma franja mientras T1 sigue abierta (queda en espera y luego falla)
if $PSQL -q -c "BEGIN; ${CITA/16:00Z/16:15Z} COMMIT;" >/dev/null 2>/tmp/t2.err; then
  echo "FALLÓ: T2 también se confirmó"; exit 1
else
  echo "T2: rechazada -> $(grep -o 'conflicting key value violates exclusion constraint "[a-z_]*"' /tmp/t2.err)"
fi
wait

$PSQL -q -v ON_ERROR_STOP=1 <<'SQL'
DELETE FROM citas WHERE consultorio_id = (SELECT id FROM consultorios WHERE nombre = 'Prueba concurrencia');
DELETE FROM pacientes WHERE consultorio_id = (SELECT id FROM consultorios WHERE nombre = 'Prueba concurrencia');
DELETE FROM nutriologos WHERE consultorio_id = (SELECT id FROM consultorios WHERE nombre = 'Prueba concurrencia');
DELETE FROM usuarios WHERE email = 'concurrencia@prueba.mx';
DELETE FROM consultorios WHERE nombre = 'Prueba concurrencia';
SQL
echo "OK  aislamiento comprobado"

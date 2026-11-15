// Prepara el escenario de UN participante en el stack de usabilidad (usabilidad/levantar.sh), con datos ficticios y
// aislados: cada participante tiene su propio consultorio, así que nadie ve ni estropea lo del anterior.
//
//   node usabilidad/preparar-sesion.mjs nutriologa P1   → cuenta de la nutrióloga + plantilla «Reducción 1,600 kcal»
//   node usabilidad/preparar-sesion.mjs paciente P1     → paciente con plan activo e invitación enviada
//   node usabilidad/preparar-sesion.mjs activada P1     → SOLO después de que la paciente active su cuenta (tarea 1):
//                                                         siembra su serie de peso y sus avisos
// Variables: USAB_API (http://localhost:8083), USAB_MAILPIT (http://localhost:8026).
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const API = process.env.USAB_API ?? 'http://localhost:8083';
const MAILPIT = process.env.USAB_MAILPIT ?? 'http://localhost:8026';
const AQUI = path.dirname(fileURLToPath(import.meta.url));
const RAIZ = path.resolve(AQUI, '..');
const CONTRASENA = 'Usabilidad-2027-clinica';
const [modo, participante] = process.argv.slice(2);
assert.ok(
  ['nutriologa', 'paciente', 'activada'].includes(modo) && /^P\d+$/.test(participante ?? ''),
  'Uso: node usabilidad/preparar-sesion.mjs <nutriologa|paciente|activada> <P1|P2|…>',
);
const id = participante.toLowerCase();
const CORREO_NUTRIOLOGA = `${id}-nutriologa@usabilidad.test`;
const CORREO_PACIENTE = `${id}-paciente@usabilidad.test`;
const HOY = new Date().toISOString().slice(0, 10);

async function llamar(metodo, ruta, token, cuerpo) {
  const r = await fetch(`${API}/api${ruta}`, {
    method: metodo,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await r.text();
  assert.ok(r.ok, `${metodo} ${ruta} respondió ${r.status}: ${texto}`);
  return texto ? JSON.parse(texto) : null;
}

function sql(consulta) {
  return execFileSync(
    'docker',
    [
      'compose', '-p', 'nutrisaas-usab', '--env-file', path.join(AQUI, '.env.usabilidad'),
      '-f', path.join(RAIZ, 'docker-compose.yml'), '-f', path.join(RAIZ, 'docker-compose.local.yml'),
      '-f', path.join(AQUI, 'docker-compose.usabilidad.yml'),
      'exec', '-T', 'db', 'psql', '-v', 'ON_ERROR_STOP=1', '-U', 'nutrisaas', '-d', 'nutrisaas', '-At', '-c', consulta,
    ],
    { encoding: 'utf8' },
  ).trim();
}

async function entrarOCrear() {
  try {
    return (await llamar('POST', '/auth/login', null, { email: CORREO_NUTRIOLOGA, password: CONTRASENA })).tokenAcceso;
  } catch {
    const registro = await llamar('POST', '/auth/registro', null, {
      consultorio: `NutriSalud ${participante}`, nombre: 'Laura', primerApellido: 'Méndez', segundoApellido: 'Torres',
      email: CORREO_NUTRIOLOGA, password: CONTRASENA,
    });
    return registro.tokenAcceso;
  }
}

/** Alimentos del catálogo de ejemplo por nombre (existen en el perfil de desarrollo). */
async function alimentos(token, ...nombres) {
  const resultado = {};
  for (const nombre of nombres) {
    const { contenido } = await llamar('GET', `/catalogo/alimentos?q=${encodeURIComponent(nombre)}&size=50`, token);
    const hallado = contenido.find((a) => a.nombre === nombre);
    assert.ok(hallado, `El catálogo de ejemplo no trae «${nombre}»`);
    resultado[nombre] = hallado;
  }
  return resultado;
}

const subgrupoDe = async (token, nombre) =>
  (await llamar('GET', '/catalogo/grupos', token)).flatMap((g) => g.subgrupos).find((s) => s.nombre === nombre);

async function armarPlan(token, planId, nombre, kcal, desayuno) {
  const cereales = await subgrupoDe(token, 'Cereales sin grasa');
  await llamar('PUT', `/planes/${planId}`, token, {
    nombre, formulaGeb: 'MIFFLIN_ST_JEOR', factorActividad: 1.55, kcalObjetivo: kcal, proteinaPct: 20, lipidosPct: 30,
  });
  await llamar('PUT', `/planes/${planId}/distribucion`, token, {
    celdas: [{ tiempoComida: 'DESAYUNO', subgrupoId: cereales.id, equivalentes: 2 }],
  });
  await llamar('PUT', `/planes/${planId}/menu`, token, {
    elementos: desayuno.map(([alimento, equivalentes]) => ({ diaSemana: 1, tiempoComida: 'DESAYUNO', alimentoId: alimento.id, equivalentes })),
  });
  await llamar('POST', `/planes/${planId}/copiar-dia`, token, { origen: 1, destinos: [2, 3, 4, 5, 6, 7] });
}

const nacimiento = (anios) => {
  const f = new Date();
  f.setFullYear(f.getFullYear() - anios);
  return f.toISOString().slice(0, 10);
};

if (modo === 'nutriologa') {
  const token = await entrarOCrear();
  const { 'Tortilla de maíz': tortilla, 'Huevo entero': huevo } = await alimentos(token, 'Tortilla de maíz', 'Huevo entero');
  const plantilla = await llamar('POST', '/planes/plantillas', token, { nombre: 'Reducción 1,600 kcal' });
  await armarPlan(token, plantilla.id, 'Reducción 1,600 kcal', 1600, [[tortilla, 2], [huevo, 1]]);
  for (const [nombre, apellido, anios, sexo] of [['Jorge', 'Santiago', 40, 'M'], ['Luisa', 'Ramos', 35, 'F']]) {
    await llamar('POST', '/pacientes', token, { nombre, primerApellido: apellido, fechaNacimiento: nacimiento(anios), sexo, consentimiento: true });
  }
  console.log(`\n${participante} · NUTRIÓLOGA\n  Web:        http://localhost:5174\n  Correo:     ${CORREO_NUTRIOLOGA}\n  Contraseña: ${CONTRASENA}\n  Ya existe la plantilla «Reducción 1,600 kcal» y dos pacientes de ejemplo.`);
}

if (modo === 'paciente') {
  const token = await entrarOCrear();
  const { 'Huevo entero': huevo, 'Tortilla de maíz': tortilla, 'Papaya picada': papaya } = await alimentos(token, 'Huevo entero', 'Tortilla de maíz', 'Papaya picada');
  const carolina = await llamar('POST', '/pacientes', token, {
    nombre: 'Carolina', primerApellido: 'Vega', segundoApellido: 'Ruiz', fechaNacimiento: nacimiento(33), sexo: 'F',
    emailContacto: CORREO_PACIENTE, consentimiento: true,
  });
  await llamar('POST', `/pacientes/${carolina.id}/consultas`, token, { pesoKg: 73.0, tallaCm: 164 });
  // La consulta se fecha hace 30 días: el mismo día la consulta de la nutrióloga gana sobre el registro de la paciente y
  // el peso que ella registre hoy (tarea 3) no contaría en su progreso.
  sql(`UPDATE consultas SET fecha = now() - interval '30 days' WHERE paciente_id = ${carolina.id}`);
  const plan = await llamar('POST', `/pacientes/${carolina.id}/planes`, token, { nombre: 'Plan de Carolina' });
  await armarPlan(token, plan.id, 'Plan de Carolina', 1600, [[huevo, 1], [tortilla, 2], [papaya, 1]]);
  await llamar('POST', `/planes/${plan.id}/activar`, token, { desde: HOY });
  await llamar('POST', `/pacientes/${carolina.id}/invitacion`, token, { email: CORREO_PACIENTE });
  console.log(`\n${participante} · PACIENTE (Carolina Vega)\n  1. Muestra el correo de invitación en Mailpit: ${MAILPIT}  (a ${CORREO_PACIENTE})\n  2. La paciente activa su cuenta en la app con el código (tarea 1).\n  3. DESPUÉS corre:  node usabilidad/preparar-sesion.mjs activada ${participante}\n\n  Respuestas esperadas: desayuno de hoy = «Huevo entero, Papaya picada y Tortilla de maíz»; en el último mes baja 2.2 kg\n  (73.0 → 70.8) una vez que registre 70.8 kg hoy (tarea 3).`);
}

if (modo === 'activada') {
  const usuario = sql(`SELECT id FROM usuarios WHERE email = '${CORREO_PACIENTE}' AND rol = 'PACIENTE'`);
  assert.ok(usuario, `${CORREO_PACIENTE} todavía no activó su cuenta`);
  const paciente = sql(`SELECT id || '|' || consultorio_id FROM pacientes WHERE usuario_id = ${usuario}`);
  const [pacienteId, consultorioId] = paciente.split('|');
  // Serie de peso del último mes (sin el de hoy: lo registra la paciente en la tarea 3).
  const puntos = [[29, 73.0], [22, 72.4], [15, 71.9], [8, 71.4], [3, 71.1]];
  sql(puntos.map(([dias, peso]) => `INSERT INTO registros_progreso (consultorio_id, paciente_id, fecha, peso_kg)
      VALUES (${consultorioId}, ${pacienteId}, current_date - ${dias}, ${peso}) ON CONFLICT DO NOTHING;`).join('\n'));
  // Tres avisos: el más reciente es el de la cita (tarea 5).
  sql(`INSERT INTO notificaciones (usuario_id, tipo, titulo, mensaje, referencia_id, leida_en, created_at) VALUES
    (${usuario}, 'PROGRESO', '¿Ya te pesaste esta semana?', 'Registra tu peso para que tu nutrióloga vea tu avance.', NULL, now() - interval '6 days', now() - interval '8 days'),
    (${usuario}, 'PLAN', 'Tienes un plan nuevo', 'Laura Méndez activó tu plan «Plan de Carolina».', NULL, NULL, now() - interval '3 days'),
    (${usuario}, 'CITA', 'Tu cita es el jueves', 'Jueves a las 10:00 con Laura Méndez en NutriSalud ${participante}.', NULL, NULL, now() - interval '2 hours');`);
  console.log(`${participante}: serie de peso (5 puntos) y 3 avisos sembrados. El aviso más reciente es «Tu cita es el jueves».`);
}

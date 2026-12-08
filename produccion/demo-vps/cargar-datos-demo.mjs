// Datos de demostración para el despliegue en un VPS (docs/operacion/despliegue-demo-vps.md): crea la cuenta
// demo@nutrisalud.mx (consultorio NutriSalud), 6 pacientes ficticios con su consulta, la plantilla «Reducción 1,600 kcal»
// y el plan activo de Ana López. Solo usa la API pública, es idempotente (si ya hay pacientes no hace nada) y necesita
// los alimentos de ejemplo cargados (nutrisaas-backend/src/main/resources/db/dev/V2_1__alimentos_desarrollo.sql).
// Uso: node produccion/demo-vps/cargar-datos-demo.mjs https://TU-URL
// La cuenta debe existir: se crea antes con POST /api/auth/registro (ver la guía). Todos los datos son ficticios.
import assert from 'node:assert/strict';
const API = process.argv[2];
const HOY = new Date().toISOString().slice(0, 10);
const nacimiento = (a) => { const f = new Date(); f.setFullYear(f.getFullYear() - a); return f.toISOString().slice(0, 10); };
async function llamar(m, ruta, token, cuerpo) {
  const r = await fetch(`${API}/api${ruta}`, { method: m, headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) }, body: cuerpo ? JSON.stringify(cuerpo) : undefined });
  const t = await r.text(); assert.ok(r.ok, `${m} ${ruta} → ${r.status}: ${t}`); return t ? JSON.parse(t) : null;
}
const token = (await llamar('POST', '/auth/login', null, { email: 'demo@nutrisalud.mx', password: 'Demo-nutrisaas-2027' })).tokenAcceso;
const existentes = (await llamar('GET', '/pacientes?size=50', token)).contenido ?? [];
if (existentes.length > 0) { console.log(`Ya hay ${existentes.length} pacientes: no se vuelve a sembrar.`); process.exit(0); }
const alimento = async (n) => (await llamar('GET', `/catalogo/alimentos?q=${encodeURIComponent(n)}&size=20`, token)).contenido.find((a) => a.nombre === n);
const cereales = (await llamar('GET', '/catalogo/grupos', token)).flatMap((g) => g.subgrupos).find((s) => s.nombre === 'Cereales sin grasa');
const [tortilla, huevo, papaya] = await Promise.all([alimento('Tortilla de maíz'), alimento('Huevo entero'), alimento('Papaya picada')]);

async function armar(planId, nombre) {
  await llamar('PUT', `/planes/${planId}`, token, { nombre, formulaGeb: 'MIFFLIN_ST_JEOR', factorActividad: 1.55, kcalObjetivo: 1600, proteinaPct: 20, lipidosPct: 30 });
  await llamar('PUT', `/planes/${planId}/distribucion`, token, { celdas: [{ tiempoComida: 'DESAYUNO', subgrupoId: cereales.id, equivalentes: 2 }] });
  await llamar('PUT', `/planes/${planId}/menu`, token, { elementos: [[huevo, 1], [tortilla, 2], [papaya, 1]].map(([a, e]) => ({ diaSemana: 1, tiempoComida: 'DESAYUNO', alimentoId: a.id, equivalentes: e })) });
  await llamar('POST', `/planes/${planId}/copiar-dia`, token, { origen: 1, destinos: [2, 3, 4, 5, 6, 7] });
}
const plantilla = await llamar('POST', '/planes/plantillas', token, { nombre: 'Reducción 1,600 kcal' });
await armar(plantilla.id, 'Reducción 1,600 kcal');

const gente = [
  ['Ana', 'López', 'Ruiz', 31, 'F', 68.5, 162, 'ana.lopez@correo.mx'],
  ['Jorge', 'Santiago', 'Cruz', 40, 'M', 80.0, 175],
  ['María', 'Fernández', 'Gómez', 28, 'F', 61.2, 158],
  ['Luis', 'Hernández', 'Pérez', 52, 'M', 92.4, 170],
  ['Sofía', 'Ramírez', 'Torres', 24, 'F', 55.8, 165],
  ['Carlos', 'Martínez', 'Díaz', 36, 'M', 85.1, 178],
];
let ana;
for (const [n, a1, a2, edad, sexo, peso, talla, correo] of gente) {
  const p = await llamar('POST', '/pacientes', token, { nombre: n, primerApellido: a1, segundoApellido: a2, fechaNacimiento: nacimiento(edad), sexo, emailContacto: correo, consentimiento: true });
  await llamar('POST', `/pacientes/${p.id}/consultas`, token, { pesoKg: peso, tallaCm: talla, motivo: 'Primera consulta' });
  if (n === 'Ana') ana = p;
}
const plan = await llamar('POST', `/pacientes/${ana.id}/planes`, token, { nombre: 'Plan de demostración' });
await armar(plan.id, 'Plan de demostración');
await llamar('POST', `/planes/${plan.id}/activar`, token, { desde: HOY });
console.log(`Listo: ${gente.length} pacientes, plantilla «Reducción 1,600 kcal» y plan activo de Ana (id ${ana.id}).`);

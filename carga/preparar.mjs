// Datos de partida para la prueba de carga (HU-31): 6 consultorios (una cuenta de nutriólogo cada uno) con 20 pacientes
// cada uno (120 en total), 20 de ellos con cuenta en la app móvil y un plan activo, sobre el stack de PRUEBAS (e2e/levantar.sh). Escribe carga/datos.json (no se sube).
// Uso: node carga/preparar.mjs     (solo local: acepta el certificado interno de Caddy)
import assert from 'node:assert/strict';
import { writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { codigoDeActivacion } from '../e2e/lib/correo.js';
import { sql } from '../e2e/lib/bd.js';
import { BASE } from '../e2e/lib/entorno.js';

process.env.NODE_TLS_REJECT_UNAUTHORIZED = '0';
const CONSULTORIOS = 6;
const PACIENTES_POR_CONSULTORIO = 20;
const MOVILES_POR_CONSULTORIO = 4; // 6 × 4 = 24 cuentas móviles
const MARCA = Date.now();
const CONTRASENA = 'Carga-e2e-2027-larga';
const CONTRASENA_MOVIL = 'Paciente-carga-2027';
const HOY = new Date().toISOString().slice(0, 10);

async function llamar(metodo, ruta, token, cuerpo) {
  const respuesta = await fetch(`${BASE}/api${ruta}`, {
    method: metodo,
    headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: cuerpo ? JSON.stringify(cuerpo) : undefined,
  });
  const texto = await respuesta.text();
  assert.ok(respuesta.ok, `${metodo} ${ruta} respondió ${respuesta.status}: ${texto}`);
  return texto ? JSON.parse(texto) : null;
}

const nacimiento = new Date();
nacimiento.setFullYear(nacimiento.getFullYear() - 30);
const fechaNacimiento = nacimiento.toISOString().slice(0, 10);
const nutriologos = [];
const moviles = [];

for (let c = 0; c < CONSULTORIOS; c += 1) {
  const correo = `carga${c}-${MARCA}@e2e.nutrisaas.test`;
  const registro = await llamar('POST', '/auth/registro', null, {
    consultorio: `Consultorio de carga ${c} ${MARCA}`,
    nombre: 'Carga',
    primerApellido: `Pruebas${c}`,
    email: correo,
    password: CONTRASENA,
  });
  const token = registro.tokenAcceso;
  // La prueba mide el rendimiento, no el límite del plan: se pasa el consultorio a un plan sin tope de pacientes.
  sql(`UPDATE suscripciones SET plan_id = (SELECT id FROM planes_suscripcion WHERE max_pacientes IS NULL ORDER BY id LIMIT 1)
       WHERE consultorio_id = (SELECT consultorio_id FROM nutriologos n JOIN usuarios u ON u.id = n.usuario_id WHERE u.email = '${correo}')`);

  const grupos = await llamar('GET', '/catalogo/grupos', token);
  const subgrupo = grupos.flatMap((g) => g.subgrupos).find((s) => s.nombre === 'Cereales sin grasa');
  const tortilla = await llamar('POST', '/catalogo/alimentos', token, {
    fuente: 'PROPIO',
    nombre: 'Tortilla de maíz',
    subgrupoId: subgrupo.id,
    gramosEquivalente: 30,
    energiaKcal100g: 218,
    proteinaG100g: 5.7,
    lipidosG100g: 2.9,
    hidratosG100g: 44.6,
  });

  const pacientes = [];
  for (let i = 0; i < PACIENTES_POR_CONSULTORIO; i += 1) {
    const conCuenta = i < MOVILES_POR_CONSULTORIO;
    const email = `paciente${c}-${i}-${MARCA}@correo.test`;
    const p = await llamar('POST', '/pacientes', token, {
      nombre: `Paciente${c}x${i}`,
      primerApellido: 'Carga',
      segundoApellido: 'Prueba',
      fechaNacimiento,
      sexo: i % 2 === 0 ? 'F' : 'M',
      emailContacto: conCuenta ? email : undefined,
      consentimiento: true,
    });
    await llamar('POST', `/pacientes/${p.id}/consultas`, token, { pesoKg: 60 + (i % 30), tallaCm: 150 + (i % 35) });
    pacientes.push(p.id);
    if (!conCuenta) continue;

    const plan = await llamar('POST', `/pacientes/${p.id}/planes`, token, { nombre: 'Plan de carga' });
    await llamar('PUT', `/planes/${plan.id}`, token, {
      nombre: 'Plan de carga',
      formulaGeb: 'MIFFLIN_ST_JEOR',
      factorActividad: 1.55,
      kcalObjetivo: 1600,
      proteinaPct: 20,
      lipidosPct: 30,
    });
    await llamar('PUT', `/planes/${plan.id}/distribucion`, token, {
      celdas: [{ tiempoComida: 'DESAYUNO', subgrupoId: subgrupo.id, equivalentes: 2 }],
    });
    await llamar('PUT', `/planes/${plan.id}/menu`, token, {
      elementos: [{ diaSemana: 1, tiempoComida: 'DESAYUNO', alimentoId: tortilla.id, equivalentes: 2 }],
    });
    await llamar('POST', `/planes/${plan.id}/copiar-dia`, token, { origen: 1, destinos: [2, 3, 4, 5, 6, 7] });
    await llamar('POST', `/planes/${plan.id}/activar`, token, { desde: HOY });
    await llamar('POST', `/pacientes/${p.id}/invitacion`, token, { email });
    const codigo = await codigoDeActivacion(email);
    await llamar('POST', '/auth/movil/activar', null, { email, codigo, password: CONTRASENA_MOVIL });
    moviles.push({ email, password: CONTRASENA_MOVIL });
  }
  nutriologos.push({ email: correo, password: CONTRASENA, pacientes });
}

const aqui = path.dirname(fileURLToPath(import.meta.url));
await writeFile(path.join(aqui, 'datos.json'), JSON.stringify({ nutriologos, moviles }, null, 2));
console.log(`Listo: ${nutriologos.length} consultorios, ${nutriologos.length * PACIENTES_POR_CONSULTORIO} pacientes, ${moviles.length} cuentas móviles con plan activo → carga/datos.json`);

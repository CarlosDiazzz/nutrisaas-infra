// Regresión de extremo a extremo (HU-31): el recorrido principal de los cuatro Sprints contra el stack de producción
// levantado en local (e2e/levantar.sh). Es UNA historia encadenada: los pasos comparten el consultorio y a Ana, por eso
// corre en orden y con un solo trabajador. La web se maneja con el navegador; la app móvil, con las mismas peticiones
// HTTP que envía la app (no hay emulador).
import { readFile } from 'node:fs/promises';

import { expect, test } from '@playwright/test';

import { llamar, llamarOk, nacimientoHaceAnios } from '../lib/api.js';
import { sql } from '../lib/bd.js';
import { codigoDeActivacion, correosPara, esperarCorreo } from '../lib/correo.js';
import { ADMIN } from '../lib/entorno.js';

const MARCA = Date.now();
const NUTRIOLOGO = {
  consultorio: `NutriSalud E2E ${MARCA}`,
  correo: `laura-${MARCA}@e2e.nutrisaas.test`,
  contrasena: 'Una-contrasena-larga-1',
};
const ANA = {
  correo: `ana-${MARCA}@correo.test`,
  contrasena: 'Contrasena-de-Ana-1',
  id: null,
  planUrl: null,
};
const AYER = new Date(Date.now() - 86_400_000).toISOString().slice(0, 10);

test.describe.configure({ mode: 'serial' });

/** Cada prueba trabaja con una página que acumula los errores de JavaScript y de red inesperados. */
test.beforeEach(async ({ page }, info) => {
  info.errores = [];
  page.on('pageerror', (e) => info.errores.push(`pageerror: ${e.message}`));
  page.on('requestfailed', (r) =>
    info.errores.push(`petición fallida: ${r.method()} ${r.url()} ${r.failure()?.errorText}`),
  );
  page.on('response', (r) => {
    // 401 al renovar sin sesión (cookie ausente) y los rechazos que una prueba provoca a propósito son esperados.
    const esperado = r.status() === 401 && r.url().endsWith('/api/auth/refresh');
    if (r.status() >= 500 && !esperado) info.errores.push(`respuesta ${r.status()}: ${r.url()}`);
  });
});
test.afterEach(async ({}, info) => {
  expect(info.errores, 'errores de JavaScript o respuestas 5xx').toEqual([]);
});

async function entrar(page, correo, contrasena, destino) {
  await page.goto('/login');
  await page.getByLabel('Correo electrónico').fill(correo);
  await page.getByLabel('Contraseña').fill(contrasena);
  await page.getByRole('button', { name: 'Iniciar sesión' }).click();
  await page.waitForURL(`**${destino}`);
}
const entrarNutriologo = (page) =>
  entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');

async function tokenNutriologo(request) {
  const sesion = await llamarOk(request, 'POST', '/auth/login', {
    cuerpo: { email: NUTRIOLOGO.correo, password: NUTRIOLOGO.contrasena },
  });
  return sesion.tokenAcceso;
}

test('1. Un consultorio nuevo se registra y queda en periodo de prueba', async ({ page }) => {
  await page.goto('/registro');
  await page.getByLabel('Nombre del consultorio').fill(NUTRIOLOGO.consultorio);
  await page.getByLabel('Nombre(s)').fill('Laura');
  await page.getByLabel('Primer apellido').fill('Méndez');
  await page.getByLabel('Correo electrónico').fill(NUTRIOLOGO.correo);
  await page.getByLabel('Contraseña').fill(NUTRIOLOGO.contrasena);
  await page.getByRole('button', { name: 'Crear cuenta' }).click();
  await page.waitForURL('**/nutriologo');
  await expect(page.getByText('Laura Méndez').first()).toBeVisible();
  await expect(page.getByText('Estás en tu periodo de prueba.')).toBeVisible();
});

test('2. La nutrióloga registra a Ana con su expediente', async ({ page }) => {
  await entrarNutriologo(page);
  await page.getByRole('link', { name: 'Pacientes' }).click();
  await page.getByRole('button', { name: 'Nuevo paciente' }).click();
  await page.getByLabel('Nombre(s) *').fill('Ana');
  await page.getByLabel('Primer apellido *').fill('López');
  await page.getByLabel('Segundo apellido').fill('Ruiz');
  await page.getByLabel('Fecha de nacimiento *').fill(nacimientoHaceAnios(31));
  await page.getByLabel('Sexo *').selectOption('F');
  await page.getByLabel('Correo electrónico').fill(ANA.correo);
  await page.getByLabel('Teléfono').fill('9511234567');
  await page.getByText('El paciente leyó el aviso de privacidad').click();
  await page.getByRole('button', { name: 'Guardar paciente' }).click();
  await page.waitForURL('**/nutriologo/pacientes/*?tab=antecedentes');
  ANA.id = page.url().match(/pacientes\/(\d+)/)[1];

  await page.getByLabel('Antecedentes heredofamiliares').fill('Madre con diabetes tipo 2.');
  await page.getByLabel('Nivel de actividad física').selectOption('SEDENTARIO');
  await page.getByLabel('Objetivo del tratamiento').fill('Reducir 5 kg');
  await page.getByRole('button', { name: 'Guardar antecedentes' }).click();
  await expect(page.getByText('Los antecedentes se guardaron correctamente.')).toBeVisible();
  await page.getByRole('button', { name: 'Agregar', exact: true }).click();
  await page.getByLabel('Sustancia').fill('Lactosa');
  await page.getByLabel('Tipo').selectOption('INTOLERANCIA');
  await page.getByRole('dialog').getByRole('button', { name: 'Agregar' }).click();
  await expect(page.getByRole('cell', { name: 'Lactosa', exact: true })).toBeVisible();
});

test('3. Agenda una cita y llega el recordatorio al correo de Ana', async ({ page }) => {
  await entrarNutriologo(page);
  await page.getByRole('button', { name: 'Nueva cita' }).click();
  await page.getByRole('combobox', { name: 'Paciente *' }).fill('Ana');
  await page.getByRole('listbox').getByRole('button').first().click();
  await page.getByRole('button', { name: 'Agendar', exact: true }).click();
  await expect(page.getByRole('dialog')).toHaveCount(0);

  const correo = await esperarCorreo(ANA.correo, /^Recordatorio de tu cita/, 90);
  expect(correo.From.Name).toBe(NUTRIOLOGO.consultorio);
  // La tarea corre cada 5 s en este stack: aun así el recordatorio se envía una sola vez.
  await page.waitForTimeout(12_000);
  const recordatorios = (await correosPara(ANA.correo)).filter((m) =>
    /^Recordatorio/.test(m.Subject),
  );
  expect(recordatorios).toHaveLength(1);
});

test('4. Registra una consulta con mediciones', async ({ page }) => {
  await entrarNutriologo(page);
  await page.goto(`/nutriologo/pacientes/${ANA.id}?tab=consultas`);
  await page.getByRole('button', { name: 'Nueva consulta' }).click();
  await page.getByLabel('Peso (kg) *').fill('68.5');
  await page.getByLabel('Talla (cm) *').fill('162');
  await expect(page.getByRole('dialog').getByText('Preobesidad')).toBeVisible();
  await page.getByLabel('Motivo').fill('Primera consulta');
  await page.getByRole('button', { name: 'Guardar consulta' }).click();
  await expect(page.getByRole('cell', { name: '26.1 Preobesidad', exact: true })).toBeVisible();
});

test('5. Calcula el requerimiento energético y de macronutrientes', async ({ page }) => {
  await entrarNutriologo(page);
  await page.goto(`/nutriologo/pacientes/${ANA.id}`);
  await page.getByRole('tab', { name: 'Planes' }).click();
  await page.getByRole('button', { name: 'Nuevo plan' }).click();
  await page.getByLabel('Nombre del plan *').fill('Plan E2E');
  await page.getByRole('button', { name: 'Crear plan' }).click();
  await page.waitForURL(/\/planes\/\d+/);
  ANA.planUrl = new URL(page.url()).pathname;

  await expect(page.getByText('2,141.3 kcal')).toBeVisible();
  await page.getByRole('radio', { name: /Mifflin-St Jeor/ }).click();
  await page.getByLabel('Factor de actividad').fill('1.55');
  await page.getByLabel('Energía del plan (kcal/día)').fill('1600');
  await page.getByLabel('Porcentaje de proteínas').fill('20');
  await page.getByLabel('Porcentaje de lípidos').fill('30');
  await expect(page.getByText('Déficit de 541.3 kcal respecto al GET.')).toBeVisible();
  await expect(page.getByText('GET = 1,381.5 × 1.55')).toBeVisible();
  await expect(page.getByText('80.0 g')).toBeVisible();
  await page.getByRole('button', { name: /Guardar y continuar/ }).click();
  await expect(page.getByRole('columnheader', { name: 'Desayuno' })).toBeVisible();
});

test('6a. Captura un alimento propio (el catálogo de producción llega vacío)', async ({ page }) => {
  // Los alimentos de ejemplo solo existen en desarrollo: en producción cada consultorio importa o captura los suyos.
  await entrarNutriologo(page);
  await page.getByRole('link', { name: 'Alimentos SMAE' }).click();
  await page.getByRole('button', { name: 'Agregar alimento' }).click();
  await page.getByRole('tab', { name: 'Captura manual' }).click();
  await page.getByRole('button', { name: 'Capturar alimento' }).click();
  await page.getByLabel('Nombre en español *').fill('Tortilla de maíz');
  await page.getByLabel('Subgrupo *').selectOption({ label: 'Cereales sin grasa' });
  await page.getByLabel('Gramos de 1 equivalente *').fill('30');
  await page.getByLabel('kcal / 100 g').fill('218');
  await page.getByLabel('Proteínas (g)').fill('5.7');
  await page.getByLabel('Lípidos (g)').fill('2.9');
  await page.getByLabel('Hidratos (g)').fill('44.6');
  await page
    .getByRole('dialog')
    .getByRole('button', { name: /Guardar|Agregar alimento/ })
    .last()
    .click();
  await expect(page.getByRole('dialog')).toHaveCount(0);
  await page
    .getByPlaceholder(/Buscar/)
    .first()
    .fill('Tortilla');
  await expect(page.getByRole('cell', { name: 'Tortilla de maíz', exact: true })).toBeVisible();
});

test('6. Crea el plan con su menú, lo activa y descarga el PDF', async ({ page }) => {
  await entrarNutriologo(page);
  await page.goto(ANA.planUrl);
  await page.getByRole('button', { name: /Distribución de equivalentes/ }).click();
  await page.getByRole('spinbutton', { name: 'Cereales sin grasa, Desayuno' }).fill('2');
  await page.getByRole('button', { name: /Continuar/ }).click();

  await page.getByPlaceholder('Buscar alimento').fill('Tortilla de maíz');
  await page.getByRole('button', { name: 'Agregar Tortilla de maíz', exact: true }).click();
  await page.getByRole('menuitem', { name: 'Desayuno', exact: true }).click();
  const desayuno = page.getByRole('region', { name: 'Desayuno' });
  await expect(desayuno.getByText('Tortilla de maíz', { exact: true })).toBeVisible();
  await expect(page.getByText('Guardado')).toBeVisible();

  await page.getByRole('button', { name: /Continuar/ }).click();
  const hoja = page.getByRole('article', { name: 'Vista previa del plan' });
  await expect(hoja.getByText('1,600 kcal · P 20 % · L 30 % · HC 50 %')).toBeVisible();

  const [descarga] = await Promise.all([
    page.waitForEvent('download'),
    page.getByRole('button', { name: /Descargar PDF/ }).click(),
  ]);
  const bytes = await readFile(await descarga.path());
  expect(descarga.suggestedFilename()).toMatch(/^plan-lopez-\d{4}-\d{2}-\d{2}\.pdf$/);
  expect(bytes.subarray(0, 5).toString('latin1')).toBe('%PDF-');

  await page.getByRole('button', { name: /Activar plan desde/ }).click();
  await page
    .getByRole('dialog', { name: 'Activar plan' })
    .getByRole('button', { name: 'Activar plan' })
    .click();
  await expect(page.getByText('Programado').first()).toBeVisible();
  await expect(page.getByRole('button', { name: 'Duplicar para editar' })).toBeVisible();
});

test('7. Invita a Ana; Ana activa su cuenta y registra su peso', async ({ page, request }) => {
  await entrarNutriologo(page);
  await page.goto(`/nutriologo/pacientes/${ANA.id}?tab=consultas`);
  const tarjeta = page.getByRole('region', { name: 'Aplicación móvil' });
  await tarjeta.getByRole('button', { name: 'Invitar a la app' }).click();
  await page.getByRole('button', { name: 'Enviar invitación' }).click();
  await expect(tarjeta.getByText('Invitación pendiente')).toBeVisible();

  const codigo = await codigoDeActivacion(ANA.correo);
  const sesion = await llamarOk(request, 'POST', '/auth/movil/activar', {
    cuerpo: { email: ANA.correo, codigo, password: ANA.contrasena },
  });
  expect(sesion.accessToken && sesion.refreshToken).toBeTruthy();

  const inicio = await llamarOk(request, 'GET', '/paciente/inicio', { token: sesion.accessToken });
  expect(inicio).toBeTruthy();
  await llamarOk(request, 'PUT', `/paciente/registros/${AYER}`, {
    token: sesion.accessToken,
    cuerpo: { pesoKg: 67.3 },
  });
  const progreso = await llamarOk(request, 'GET', '/paciente/progreso?rango=TODO', {
    token: sesion.accessToken,
  });
  const punto = progreso.puntos.find((p) => p.fecha === AYER);
  expect(punto.pesoKg).toBe(67.3);
  expect(punto.origen).toBe('PACIENTE');

  await page.reload();
  await expect(tarjeta.getByText('Cuenta activa')).toBeVisible();
});

test('8. La web muestra el progreso de Ana', async ({ page }) => {
  await entrarNutriologo(page);
  await page.goto(`/nutriologo/pacientes/${ANA.id}?tab=progreso`);
  await expect(page.getByRole('img', { name: /Gráfica del peso/ })).toBeVisible();
  await expect(page.getByText(/67\.3/).first()).toBeVisible();
});

test('9. El administrador ve el consultorio y registra un pago', async ({ page }) => {
  await entrar(page, ADMIN.correo, ADMIN.contrasena, '/admin');
  await page.goto('/admin/consultorios');
  await page.getByRole('link', { name: `Ver detalle de ${NUTRIOLOGO.consultorio}` }).click();
  await expect(page.getByRole('heading', { name: 'Historial de periodos' })).toBeVisible();
  await page.getByRole('button', { name: 'Registrar pago' }).click();
  const modal = page.getByRole('dialog', { name: 'Registrar pago y extender suscripción' });
  await modal.getByLabel('Referencia').fill(`SPEI-E2E-${MARCA}`);
  await modal.getByRole('button', { name: 'Registrar pago' }).click();
  await expect(modal).toHaveCount(0);
  await expect(page.getByText(`SPEI-E2E-${MARCA}`)).toBeVisible();
});

test('10. Un consultorio vencido queda en solo lectura', async ({ page, request }) => {
  // «Viaje en el tiempo»: los periodos del consultorio se desplazan 120 días al pasado (único atajo a la base).
  sql(`UPDATE suscripciones SET fecha_inicio = fecha_inicio - 120, fecha_fin = fecha_fin - 120
       WHERE consultorio_id = (SELECT consultorio_id FROM nutriologos n JOIN usuarios u ON u.id = n.usuario_id
                               WHERE u.email = '${NUTRIOLOGO.correo}')`);
  const token = await tokenNutriologo(request);
  // La situación se cachea unos segundos: se espera a que el servidor la vea vencida.
  let escritura;
  await expect
    .poll(
      async () => {
        escritura = await llamar(request, 'POST', '/pacientes', {
          token,
          cuerpo: {
            nombre: 'Prueba',
            primerApellido: 'Bloqueada',
            fechaNacimiento: '1990-01-01',
            sexo: 'M',
            consentimiento: true,
          },
        });
        return escritura.estado;
      },
      { timeout: 60_000 },
    )
    .toBeGreaterThanOrEqual(400);
  expect(
    escritura.cuerpo.codigo ?? escritura.cuerpo.code ?? JSON.stringify(escritura.cuerpo),
  ).toMatch(/SUSCRIPCION_VENCIDA/);
  // La lectura sigue disponible.
  expect((await llamar(request, 'GET', `/pacientes/${ANA.id}`, { token })).estado).toBe(200);

  await entrarNutriologo(page);
  await expect(page.getByText(/Tu suscripción venció el/)).toBeVisible();
  await expect(
    page.getByText(
      'Puedes consultar tu información, pero no registrar ni modificar datos hasta renovar.',
    ),
  ).toBeVisible();
  await page.goto(`/nutriologo/pacientes/${ANA.id}?tab=consultas`);
  await expect(page.getByRole('cell', { name: '26.1 Preobesidad', exact: true })).toBeVisible();
});

test('11. El administrador lo renueva y la escritura vuelve', async ({ page, request }) => {
  await entrar(page, ADMIN.correo, ADMIN.contrasena, '/admin');
  await page.goto('/admin/consultorios');
  await page.getByRole('link', { name: `Ver detalle de ${NUTRIOLOGO.consultorio}` }).click();
  await page.getByRole('button', { name: 'Registrar pago' }).click();
  const modal = page.getByRole('dialog', { name: 'Registrar pago y extender suscripción' });
  await modal.getByLabel('Referencia').fill(`SPEI-E2E-RENOVACION-${MARCA}`);
  await modal.getByRole('button', { name: 'Registrar pago' }).click();
  await expect(page.getByText(`SPEI-E2E-RENOVACION-${MARCA}`)).toBeVisible();

  const token = await tokenNutriologo(request);
  await expect
    .poll(
      async () =>
        (
          await llamar(request, 'POST', '/pacientes', {
            token,
            cuerpo: {
              nombre: 'Daniel',
              primerApellido: 'Ramírez',
              fechaNacimiento: '2000-01-05',
              sexo: 'M',
              consentimiento: true,
            },
          })
        ).estado,
      { timeout: 60_000 },
    )
    .toBe(201);

  // Misma página, otra persona: se descarta la sesión del administrador (cookie de renovación) antes de entrar.
  await page.context().clearCookies();
  await entrarNutriologo(page);
  await expect(page.getByRole('link', { name: 'Pacientes' })).toBeVisible();
  await expect(page.getByText(/Tu suscripción venció el/)).toHaveCount(0);
});

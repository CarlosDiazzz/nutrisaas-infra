// Accesibilidad (HU-31) con axe (WCAG 2.1 A/AA + buenas prácticas): CERO violaciones críticas o serias en las pantallas
// clave, más la navegación solo con teclado y el manejo del foco en los modales. Es independiente de la regresión: crea
// sus propios datos por la API.
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

import { llamarOk, nacimientoHaceAnios } from '../lib/api.js';
import { ADMIN } from '../lib/entorno.js';

const MARCA = Date.now();
const NUTRIOLOGO = {
  correo: `axe-${MARCA}@e2e.nutrisaas.test`,
  contrasena: 'Axe-e2e-2027-larga-1',
};
const ETIQUETAS = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'best-practice'];
const GRAVES = ['critical', 'serious'];
const datos = { pacienteId: null, planId: null };


test.beforeAll(async ({ playwright }) => {
  const request = await playwright.request.newContext({
    baseURL: process.env.E2E_BASE ?? 'https://localhost:8553',
    ignoreHTTPSErrors: true,
  });
  const registro = await llamarOk(request, 'POST', '/auth/registro', {
    cuerpo: {
      consultorio: `Axe ${MARCA}`,
      nombre: 'Laura',
      primerApellido: 'Méndez',
      email: NUTRIOLOGO.correo,
      password: NUTRIOLOGO.contrasena,
    },
  });
  const token = registro.tokenAcceso;
  const paciente = await llamarOk(request, 'POST', '/pacientes', {
    token,
    cuerpo: {
      nombre: 'Ana',
      primerApellido: 'López',
      fechaNacimiento: nacimientoHaceAnios(31),
      sexo: 'F',
      consentimiento: true,
    },
  });
  datos.pacienteId = paciente.id;
  await llamarOk(request, 'POST', `/pacientes/${paciente.id}/consultas`, {
    token,
    cuerpo: { pesoKg: 68.5, tallaCm: 162 },
  });
  const plan = await llamarOk(request, 'POST', `/pacientes/${paciente.id}/planes`, {
    token,
    cuerpo: { nombre: 'Plan de accesibilidad' },
  });
  datos.planId = plan.id;
  await request.dispose();
});

async function entrar(page, correo, contrasena, destino) {
  await page.goto('/login');
  await page.getByLabel('Correo electrónico').fill(correo);
  await page.getByLabel('Contraseña').fill(contrasena);
  await page.getByRole('button', { name: 'Iniciar sesión' }).click();
  await page.waitForURL(`**${destino}`);
}

/** Analiza la pantalla y falla ante cualquier violación crítica o seria; adjunta TODAS para revisarlas. */
async function revisar(page, nombre, info) {
  const { violations } = await new AxeBuilder({ page }).withTags(ETIQUETAS).analyze();
  await info.attach(`axe-${nombre}.json`, {
    body: JSON.stringify(violations, null, 2),
    contentType: 'application/json',
  });
  const graves = violations.filter((v) => GRAVES.includes(v.impact));
  const resumen = graves.map(
    (v) =>
      `${v.impact} · ${v.id}: ${v.help} (${v.nodes.length}) → ${v.nodes[0]?.target?.join(' ')}`,
  );
  expect(resumen, `Violaciones críticas o serias en «${nombre}»`).toEqual([]);
}

test.describe('axe: cero violaciones críticas o serias', () => {
  test('login', async ({ page }, info) => {
    await page.goto('/login');
    await expect(page.getByRole('button', { name: 'Iniciar sesión' })).toBeVisible();
    await revisar(page, 'login', info);
  });

  test('pacientes', async ({ page }, info) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    await page.goto('/nutriologo/pacientes');
    await expect(page.getByRole('cell', { name: /Ana López/ })).toBeVisible();
    await revisar(page, 'pacientes', info);
  });

  test('expediente del paciente', async ({ page }, info) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    await page.goto(`/nutriologo/pacientes/${datos.pacienteId}?tab=consultas`);
    await expect(page.getByRole('button', { name: 'Nueva consulta' })).toBeVisible();
    await revisar(page, 'expediente', info);
  });

  test('editor de plan', async ({ page }, info) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    await page.goto(`/nutriologo/pacientes/${datos.pacienteId}/planes/${datos.planId}`);
    await expect(page.getByLabel('Factor de actividad')).toBeVisible();
    await revisar(page, 'editor-de-plan', info);
  });

  test('Mi suscripción', async ({ page }, info) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    await page.goto('/nutriologo/consultorio?tab=suscripcion');
    await expect(page.getByText(/periodo de prueba/i).first()).toBeVisible();
    await revisar(page, 'mi-suscripcion', info);
  });

  test('panel del administrador', async ({ page }, info) => {
    await entrar(page, ADMIN.correo, ADMIN.contrasena, '/admin');
    await expect(page.getByText('Consultorios activos', { exact: true })).toBeVisible();
    await revisar(page, 'admin-panel', info);
    await page.goto('/admin/consultorios');
    await expect(page.getByRole('table')).toBeVisible();
    await revisar(page, 'admin-consultorios', info);
  });
});

test.describe('teclado y foco', () => {
  test('el login se completa solo con teclado y el foco es visible', async ({ page }) => {
    await page.goto('/login');
    await page.getByLabel('Correo electrónico').focus();
    await page.keyboard.type(NUTRIOLOGO.correo);
    await page.keyboard.press('Tab');
    await expect(page.getByLabel('Contraseña')).toBeFocused();
    await page.keyboard.type(NUTRIOLOGO.contrasena);
    // El indicador de foco no puede ser «outline: none» sin alternativa.
    const contorno = await page.getByLabel('Contraseña').evaluate((e) => {
      const estilo = getComputedStyle(e);
      return { outline: estilo.outlineStyle, sombra: estilo.boxShadow, borde: estilo.borderColor };
    });
    expect(
      contorno.outline !== 'none' || contorno.sombra !== 'none' || contorno.borde !== '',
    ).toBeTruthy();
    await page.keyboard.press('Enter');
    await page.waitForURL('**/nutriologo');
  });

  test('un modal atrapa el foco, se cierra con Escape y devuelve el foco a su botón', async ({
    page,
  }) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    await page.goto('/nutriologo/pacientes');
    const disparador = page.getByRole('button', { name: 'Nuevo paciente' });
    await disparador.focus();
    await page.keyboard.press('Enter');
    const modal = page.getByRole('dialog');
    await expect(modal).toBeVisible();
    // El foco entra al modal…
    await expect.poll(() => modal.evaluate((m) => m.contains(document.activeElement))).toBe(true);
    // …y no escapa con Tab ni con Shift+Tab (se recorren más elementos de los que tiene el modal).
    for (let i = 0; i < 40; i += 1) {
      await page.keyboard.press('Tab');
      expect(
        await modal.evaluate((m) => m.contains(document.activeElement)),
        `Tab ${i + 1} dentro del modal`,
      ).toBe(true);
    }
    for (let i = 0; i < 40; i += 1) {
      await page.keyboard.press('Shift+Tab');
      expect(
        await modal.evaluate((m) => m.contains(document.activeElement)),
        `Shift+Tab ${i + 1} dentro del modal`,
      ).toBe(true);
    }
    await page.keyboard.press('Escape');
    await expect(modal).toHaveCount(0);
    await expect(disparador).toBeFocused();
  });

  test('la navegación principal se recorre con Tab y cada enlace se activa con Enter', async ({
    page,
  }) => {
    await entrar(page, NUTRIOLOGO.correo, NUTRIOLOGO.contrasena, '/nutriologo');
    const enlace = page.getByRole('link', { name: 'Pacientes' });
    await enlace.focus();
    await expect(enlace).toBeFocused();
    await page.keyboard.press('Enter');
    await page.waitForURL('**/nutriologo/pacientes');
  });
});

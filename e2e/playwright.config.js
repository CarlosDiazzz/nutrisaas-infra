import { defineConfig } from '@playwright/test';

// El stack se levanta con e2e/levantar.sh (HTTPS con el certificado interno de Caddy → ignoreHTTPSErrors).
export default defineConfig({
  testDir: './tests',
  globalSetup: './esperar-stack.js',
  timeout: 90_000,
  expect: { timeout: 15_000 },
  // El recorrido es una historia encadenada: un solo trabajador y en orden.
  workers: 1,
  fullyParallel: false,
  retries: 0,
  reporter: [['list'], ['html', { open: 'never', outputFolder: 'informe' }]],
  use: {
    baseURL: process.env.E2E_BASE ?? 'https://localhost:8553',
    ignoreHTTPSErrors: true,
    locale: 'es-MX',
    timezoneId: 'America/Mexico_City',
    channel: 'chromium',
    viewport: { width: 1280, height: 800 },
    trace: 'retain-on-failure',
    screenshot: 'only-on-failure',
  },
});

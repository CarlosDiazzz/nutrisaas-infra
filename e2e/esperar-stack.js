import { request } from '@playwright/test';

import { BASE } from './lib/entorno.js';

const SEGUIDAS = 5;

/**
 * Espera a que el stack esté ESTABLE antes de la primera prueba: la API responde UP por Caddy varias veces seguidas.
 * Sin esto, justo después de levantar el stack Docker crea sus interfaces de red y Chromium aborta las primeras
 * peticiones con net::ERR_NETWORK_CHANGED (una carrera del arranque, no un defecto de la aplicación).
 */
export default async function esperarStack() {
  const contexto = await request.newContext({ baseURL: BASE, ignoreHTTPSErrors: true });
  const limite = Date.now() + 120_000;
  let seguidas = 0;
  while (seguidas < SEGUIDAS && Date.now() < limite) {
    const arriba = await contexto
      .get('/api/actuator/health', { timeout: 3_000 })
      .then(async (r) => r.ok() && (await r.json()).status === 'UP')
      .catch(() => false);
    seguidas = arriba ? seguidas + 1 : 0;
    await new Promise((resolver) => setTimeout(resolver, 1_000));
  }
  await contexto.dispose();
  if (seguidas < SEGUIDAS)
    throw new Error(`El stack de ${BASE} no quedó estable (¿corriste e2e/levantar.sh?)`);
}

import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const RAIZ = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** Variables del stack de pruebas (e2e/.env.e2e, creado por levantar.sh) o del entorno si no existe el archivo. */
function leerEnv() {
  try {
    return Object.fromEntries(
      readFileSync(path.join(RAIZ, '.env.e2e'), 'utf8')
        .split('\n')
        .filter((l) => l.includes('=') && !l.startsWith('#'))
        .map((l) => [l.slice(0, l.indexOf('=')), l.slice(l.indexOf('=') + 1)]),
    );
  } catch {
    return {};
  }
}

const env = { ...leerEnv(), ...process.env };

export const ADMIN = {
  correo: env.NUTRISAAS_ADMIN_EMAIL,
  contrasena: env.NUTRISAAS_ADMIN_PASSWORD,
};
export const MAILPIT = env.E2E_MAILPIT ?? `http://localhost:${env.MAILPIT_PUERTO ?? 8026}`;
export const BASE = env.E2E_BASE ?? `https://localhost:${env.HTTPS_PUERTO ?? 8553}`;
export const PG = { usuario: env.POSTGRES_USER, base: env.POSTGRES_DB };

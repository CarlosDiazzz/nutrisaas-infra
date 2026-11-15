import { execFileSync } from 'node:child_process';
import path from 'node:path';

import { PG, RAIZ } from './entorno.js';

const ARCHIVOS = [
  'produccion/docker-compose.prod.yml',
  'produccion/docker-compose.ensayo.yml',
  'e2e/docker-compose.e2e.yml',
];

/**
 * Ejecuta SQL en la base del stack de PRUEBAS. Es el único atajo fuera de la interfaz y la API: hace falta para
 * «viajar en el tiempo» (que un periodo de suscripción ya haya vencido). Nunca apunta a producción.
 */
export function sql(consulta) {
  const raiz = path.resolve(RAIZ, '..');
  return execFileSync(
    'docker',
    [
      'compose',
      '-p',
      'nutrisaas-e2e',
      '--env-file',
      path.join(RAIZ, '.env.e2e'),
      ...ARCHIVOS.flatMap((a) => ['-f', path.join(raiz, a)]),
      'exec',
      '-T',
      'db',
      'psql',
      '-v',
      'ON_ERROR_STOP=1',
      '-U',
      PG.usuario,
      '-d',
      PG.base,
      '-At',
      '-c',
      consulta,
    ],
    { encoding: 'utf8' },
  ).trim();
}

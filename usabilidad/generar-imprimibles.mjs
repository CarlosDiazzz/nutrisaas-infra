// Genera docs/sprint-4/usabilidad/materiales-imprimibles.{html,pdf} desde los Markdown del protocolo, para que los
// materiales impresos nunca se desfasen de los documentos. Uso: node usabilidad/generar-imprimibles.mjs
import { readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { chromium } from '@playwright/test';
import { marked } from 'marked';

const AQUI = path.dirname(fileURLToPath(import.meta.url));
const DOCS = path.resolve(AQUI, '../docs/sprint-4/usabilidad');
const PIEZAS = ['consentimiento', 'tarjetas-de-tarea', 'sus', 'hoja-de-registro'];

const secciones = [];
for (const nombre of PIEZAS) {
  let md = await readFile(path.join(DOCS, `${nombre}.md`), 'utf8');
  // Las tarjetas son para el participante: sin las notas de cronómetro del moderador ni separadores.
  md = md.replace(/^---$/gm, '');
  if (nombre === 'tarjetas-de-tarea') md = md.replace(/^# Tarjetas de tarea[\s\S]*?(?=^## )/m, '');
  secciones.push(`<section class="pieza ${nombre}">${marked.parse(md)}</section>`);
}

const html = `<!doctype html>
<html lang="es"><head><meta charset="utf-8"><title>NutriSaaS · Materiales de usabilidad</title>
<style>
  @page { size: Letter; margin: 18mm 16mm; }
  body { font: 13pt/1.45 "Helvetica Neue", Arial, sans-serif; color: #111; }
  h1 { font-size: 20pt; margin: 0 0 8pt; } h2 { font-size: 16pt; margin: 16pt 0 6pt; } h3 { font-size: 15pt; margin: 14pt 0 6pt; }
  table { border-collapse: collapse; width: 100%; margin: 8pt 0; }
  th, td { border: 1px solid #555; padding: 5pt 7pt; vertical-align: top; text-align: left; }
  th { background: #eee; }
  blockquote { margin: 8pt 0; padding: 4pt 10pt; border-left: 3px solid #888; color: #333; }
  .pieza { page-break-before: always; }
  .pieza:first-child { page-break-before: auto; }
  .tarjetas-de-tarea h3 { page-break-before: always; font-size: 20pt; }
  .tarjetas-de-tarea h2 { page-break-before: always; font-size: 22pt; }
  .tarjetas-de-tarea h2:first-of-type { page-break-before: auto; }
  .tarjetas-de-tarea p, .tarjetas-de-tarea td { font-size: 17pt; }
  .sus td { height: 26pt; }
  thead:has(th:empty) { display: none; }
  code { font-family: monospace; font-size: 11pt; }
  /* El apartado «cómo se calcula» es del moderador: no se imprime en la hoja del participante. */
  .sus h2:last-of-type, .sus h2:last-of-type ~ * { display: none; }
</style></head><body>${secciones.join('\n')}</body></html>`;

const salidaHtml = path.join(DOCS, 'materiales-imprimibles.html');
await writeFile(salidaHtml, html);
const navegador = await chromium.launch({ channel: 'chromium' });
const pagina = await navegador.newPage();
await pagina.goto(`file://${salidaHtml}`);
await pagina.pdf({ path: path.join(DOCS, 'materiales-imprimibles.pdf'), format: 'Letter', printBackground: true });
await navegador.close();
console.log('Generados materiales-imprimibles.html y .pdf en', DOCS);

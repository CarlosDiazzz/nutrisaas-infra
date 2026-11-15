// Cuestionario SUS (System Usability Scale, Brooke 1996): puntaje, interpretación y promedios.
//
//   Puntaje = suma de las contribuciones × 2.5, con contribución = respuesta − 1 en los ítems IMPARES (positivos) y
//   5 − respuesta en los PARES (negativos). Rango: 0 a 100. Respuestas: enteros de 1 (totalmente en desacuerdo) a 5.
//
// Uso:  node usabilidad/sus.mjs usabilidad/resultados/sus.csv
//   CSV: participante,rol,p1,p2,…,p10   (rol = nutriologa | paciente)
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const ITEMS = 10;

/** Puntaje SUS (0–100) de un participante a partir de sus 10 respuestas (1–5). */
export function calcularSus(respuestas) {
  if (!Array.isArray(respuestas) || respuestas.length !== ITEMS) {
    throw new Error(`El SUS necesita exactamente ${ITEMS} respuestas`);
  }
  const suma = respuestas.reduce((total, respuesta, indice) => {
    if (!Number.isInteger(respuesta) || respuesta < 1 || respuesta > 5) {
      throw new Error(`Respuesta inválida en el ítem ${indice + 1}: ${respuesta} (debe ser un entero de 1 a 5)`);
    }
    const esImpar = (indice + 1) % 2 === 1; // ítem 1, 3, 5, 7, 9
    return total + (esImpar ? respuesta - 1 : 5 - respuesta);
  }, 0);
  return suma * 2.5;
}

// Escala adjetival de Bangor, Kortum y Miller (2009). Medias por adjetivo: peor imaginable 12.5, pésimo 20.3, malo 35.7,
// aceptable (OK) 50.9, bueno 71.4, excelente 85.5, mejor imaginable 90.9. Los puntos de corte son el punto medio entre
// medias consecutivas (una aproximación de uso común).
const ADJETIVOS = [
  { hasta: 16.4, etiqueta: 'Peor imaginable' },
  { hasta: 28.0, etiqueta: 'Pésimo' },
  { hasta: 43.3, etiqueta: 'Malo' },
  { hasta: 61.2, etiqueta: 'Aceptable (OK)' },
  { hasta: 78.5, etiqueta: 'Bueno' },
  { hasta: 88.2, etiqueta: 'Excelente' },
  { hasta: Infinity, etiqueta: 'Mejor imaginable' },
];

/** Adjetivo de Bangor y rango de aceptabilidad (Bangor 2008: < 50 no aceptable, 50–70 marginal, ≥ 70 aceptable). */
export function interpretarSus(puntaje) {
  if (typeof puntaje !== 'number' || Number.isNaN(puntaje) || puntaje < 0 || puntaje > 100) {
    throw new Error(`Puntaje SUS fuera de rango: ${puntaje}`);
  }
  const adjetivo = ADJETIVOS.find((a) => puntaje < a.hasta).etiqueta;
  const aceptabilidad = puntaje < 50 ? 'No aceptable' : puntaje < 70 ? 'Marginal' : 'Aceptable';
  return { adjetivo, aceptabilidad };
}

export const promedio = (numeros) => (numeros.length === 0 ? NaN : numeros.reduce((a, b) => a + b, 0) / numeros.length);

/** Lee el CSV (participante,rol,p1…p10) y devuelve las filas con su puntaje. */
export function leerSus(texto) {
  const [, ...filas] = texto.trim().split(/\r?\n/);
  return filas
    .filter((fila) => fila.trim() && !fila.trim().startsWith('#'))
    .map((fila) => {
      const [participante, rol, ...resto] = fila.split(',').map((c) => c.trim());
      const respuestas = resto.map(Number);
      return { participante, rol, puntaje: calcularSus(respuestas) };
    });
}

export function resumenSus(filas) {
  const roles = [...new Set(filas.map((f) => f.rol))];
  return {
    porParticipante: filas.map((f) => ({ ...f, ...interpretarSus(f.puntaje) })),
    porRol: Object.fromEntries(roles.map((rol) => [rol, promedio(filas.filter((f) => f.rol === rol).map((f) => f.puntaje))])),
    general: promedio(filas.map((f) => f.puntaje)),
  };
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const ruta = process.argv[2];
  if (!ruta) {
    console.error('Uso: node usabilidad/sus.mjs <sus.csv>');
    process.exit(1);
  }
  const resumen = resumenSus(leerSus(readFileSync(ruta, 'utf8')));
  console.log('| Participante | Rol | SUS | Adjetivo (Bangor) | Aceptabilidad |\n|---|---|---|---|---|');
  for (const f of resumen.porParticipante) {
    console.log(`| ${f.participante} | ${f.rol} | ${f.puntaje.toFixed(1)} | ${f.adjetivo} | ${f.aceptabilidad} |`);
  }
  for (const [rol, valor] of Object.entries(resumen.porRol)) {
    console.log(`\nPromedio ${rol}: ${valor.toFixed(1)} (${interpretarSus(valor).adjetivo}; ${interpretarSus(valor).aceptabilidad})`);
  }
  console.log(`Promedio general: ${resumen.general.toFixed(1)} (${interpretarSus(resumen.general).adjetivo}; ${interpretarSus(resumen.general).aceptabilidad})`);
}

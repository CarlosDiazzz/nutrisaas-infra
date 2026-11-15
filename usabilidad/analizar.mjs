// Éxito, tiempo y errores por tarea a partir de la hoja de registro (resultados/tareas.csv).
//
//   CSV: participante,rol,tarea,resultado,tiempo_s,errores,notas
//   resultado = exito (sin ayuda) | ayuda (la terminó con una pista del moderador) | fracaso (no la terminó o pasó el límite)
//   Tasa de éxito = éxitos sin ayuda / intentos; «con ayuda» se informa aparte. Tiempo medio: solo de las tareas con éxito.
//
// Uso:  node usabilidad/analizar.mjs usabilidad/resultados/tareas.csv
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

import { promedio } from './sus.mjs';

const RESULTADOS = ['exito', 'ayuda', 'fracaso'];

export function leerTareas(texto) {
  const [, ...filas] = texto.trim().split(/\r?\n/);
  return filas
    .filter((fila) => fila.trim() && !fila.trim().startsWith('#'))
    .map((fila, indice) => {
      const [participante, rol, tarea, resultado, tiempo, errores, ...notas] = fila.split(',').map((c) => c.trim());
      if (!RESULTADOS.includes(resultado)) throw new Error(`Fila ${indice + 2}: resultado «${resultado}» inválido (exito|ayuda|fracaso)`);
      return { participante, rol, tarea, resultado, tiempoS: Number(tiempo), errores: Number(errores), notas: notas.join(',') };
    });
}

/** Una fila por (rol, tarea) con intentos, tasas, tiempo medio de los éxitos y errores medios. */
export function analizarTareas(filas) {
  const claves = [...new Set(filas.map((f) => `${f.rol}|${f.tarea}`))];
  return claves.map((clave) => {
    const [rol, tarea] = clave.split('|');
    const grupo = filas.filter((f) => f.rol === rol && f.tarea === tarea);
    const conteo = (resultado) => grupo.filter((f) => f.resultado === resultado).length;
    const exitosos = grupo.filter((f) => f.resultado === 'exito' || f.resultado === 'ayuda');
    return {
      rol,
      tarea,
      intentos: grupo.length,
      tasaExito: conteo('exito') / grupo.length,
      tasaConAyuda: conteo('ayuda') / grupo.length,
      tasaFracaso: conteo('fracaso') / grupo.length,
      tiempoMedioS: promedio(exitosos.map((f) => f.tiempoS)),
      erroresMedios: promedio(grupo.map((f) => f.errores)),
    };
  });
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const ruta = process.argv[2];
  if (!ruta) {
    console.error('Uso: node usabilidad/analizar.mjs <tareas.csv>');
    process.exit(1);
  }
  const pct = (x) => `${(x * 100).toFixed(0)} %`;
  console.log('| Rol | Tarea | Intentos | Éxito | Con ayuda | Fracaso | Tiempo medio (s) | Errores medios |\n|---|---|---|---|---|---|---|---|');
  for (const f of analizarTareas(leerTareas(readFileSync(ruta, 'utf8')))) {
    console.log(`| ${f.rol} | ${f.tarea} | ${f.intentos} | ${pct(f.tasaExito)} | ${pct(f.tasaConAyuda)} | ${pct(f.tasaFracaso)} | ${Number.isNaN(f.tiempoMedioS) ? '—' : f.tiempoMedioS.toFixed(0)} | ${f.erroresMedios.toFixed(1)} |`);
  }
}

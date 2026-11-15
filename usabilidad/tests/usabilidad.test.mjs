import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { analizarTareas, leerTareas } from '../analizar.mjs';
import { calcularSus, interpretarSus, leerSus, promedio, resumenSus } from '../sus.mjs';

describe('calcularSus', () => {
  it('da 100 con lo mejor posible: 5 en los ítems impares y 1 en los pares', () => {
    assert.equal(calcularSus([5, 1, 5, 1, 5, 1, 5, 1, 5, 1]), 100);
  });

  it('da 0 con lo peor posible: 1 en los impares y 5 en los pares', () => {
    assert.equal(calcularSus([1, 5, 1, 5, 1, 5, 1, 5, 1, 5]), 0);
  });

  it('da 50 con todo en 3 (neutro)', () => {
    assert.equal(calcularSus(Array(10).fill(3)), 50);
  });

  it('aplica impares (respuesta − 1) y pares (5 − respuesta) × 2.5', () => {
    // impares: 3+3+4+4+3 = 17 · pares: 3+4+3+4+3 = 17 · (17 + 17) × 2.5 = 85
    assert.equal(calcularSus([4, 2, 4, 1, 5, 2, 5, 1, 4, 2]), 85);
  });

  it('rechaza respuestas fuera de 1–5, no enteras o en cantidad distinta de 10', () => {
    assert.throws(() => calcularSus([6, 1, 1, 1, 1, 1, 1, 1, 1, 1]), /ítem 1/);
    assert.throws(() => calcularSus([3, 3, 3, 3, 3, 3, 3, 3, 3, 0]), /ítem 10/);
    assert.throws(() => calcularSus([3, 3, 3, 3, 3, 3, 3, 3, 3, 2.5]), /ítem 10/);
    assert.throws(() => calcularSus([3, 3, 3]), /exactamente 10/);
  });
});

describe('interpretarSus (escala de Bangor)', () => {
  it('asigna el adjetivo y la aceptabilidad correctos', () => {
    assert.deepEqual(interpretarSus(10), { adjetivo: 'Peor imaginable', aceptabilidad: 'No aceptable' });
    assert.deepEqual(interpretarSus(35), { adjetivo: 'Malo', aceptabilidad: 'No aceptable' });
    assert.deepEqual(interpretarSus(51), { adjetivo: 'Aceptable (OK)', aceptabilidad: 'Marginal' });
    assert.deepEqual(interpretarSus(72), { adjetivo: 'Bueno', aceptabilidad: 'Aceptable' });
    assert.deepEqual(interpretarSus(85.5), { adjetivo: 'Excelente', aceptabilidad: 'Aceptable' });
    assert.deepEqual(interpretarSus(95), { adjetivo: 'Mejor imaginable', aceptabilidad: 'Aceptable' });
  });

  it('usa los límites 50 y 70 de aceptabilidad', () => {
    assert.equal(interpretarSus(49.9).aceptabilidad, 'No aceptable');
    assert.equal(interpretarSus(50).aceptabilidad, 'Marginal');
    assert.equal(interpretarSus(69.9).aceptabilidad, 'Marginal');
    assert.equal(interpretarSus(70).aceptabilidad, 'Aceptable');
  });

  it('rechaza puntajes imposibles', () => {
    assert.throws(() => interpretarSus(101), /fuera de rango/);
    assert.throws(() => interpretarSus(-1), /fuera de rango/);
  });
});

describe('resumenSus', () => {
  const csv = `participante,rol,p1,p2,p3,p4,p5,p6,p7,p8,p9,p10
# comentario
P1,nutriologa,5,1,5,1,5,1,5,1,5,1
P2,nutriologa,3,3,3,3,3,3,3,3,3,3
P3,paciente,4,2,4,1,5,2,5,1,4,2
`;

  it('calcula el SUS por participante y el promedio por rol y general', () => {
    const resumen = resumenSus(leerSus(csv));
    assert.deepEqual(resumen.porParticipante.map((f) => f.puntaje), [100, 50, 85]);
    assert.equal(resumen.porRol.nutriologa, 75);
    assert.equal(resumen.porRol.paciente, 85);
    assert.equal(resumen.general, (100 + 50 + 85) / 3);
  });

  it('promedio de una lista vacía no es un número', () => {
    assert.ok(Number.isNaN(promedio([])));
  });
});

describe('analizarTareas', () => {
  const csv = `participante,rol,tarea,resultado,tiempo_s,errores,notas
P1,nutriologa,T1,exito,60,0,
P2,nutriologa,T1,ayuda,120,2,"necesitó una pista, buscó en otro menú"
P3,nutriologa,T1,fracaso,300,3,
P1,nutriologa,T2,exito,30,0,
P2,nutriologa,T2,exito,50,1,
`;

  it('calcula éxito, éxito con ayuda y fracaso por tarea', () => {
    const [t1, t2] = analizarTareas(leerTareas(csv));
    assert.equal(t1.intentos, 3);
    assert.equal(t1.tasaExito, 1 / 3);
    assert.equal(t1.tasaConAyuda, 1 / 3);
    assert.equal(t1.tasaFracaso, 1 / 3);
    assert.equal(t2.tasaExito, 1);
  });

  it('el tiempo medio solo cuenta las tareas terminadas y los errores, todas', () => {
    const [t1, t2] = analizarTareas(leerTareas(csv));
    assert.equal(t1.tiempoMedioS, (60 + 120) / 2);
    assert.equal(t1.erroresMedios, (0 + 2 + 3) / 3);
    assert.equal(t2.tiempoMedioS, 40);
  });

  it('rechaza un resultado desconocido', () => {
    assert.throws(() => leerTareas('participante,rol,tarea,resultado,tiempo_s,errores\nP1,paciente,T1,tal vez,10,0'), /inválido/);
  });
});

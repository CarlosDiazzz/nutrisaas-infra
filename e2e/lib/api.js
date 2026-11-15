import assert from 'node:assert/strict';

/** Llamada a la API con el contexto de Playwright (acepta el certificado interno). Devuelve { estado, cuerpo }. */
export async function llamar(request, metodo, ruta, { token, cuerpo } = {}) {
  const respuesta = await request.fetch(`/api${ruta}`, {
    method: metodo,
    headers: {
      'Content-Type': 'application/json',
      ...(token && { Authorization: `Bearer ${token}` }),
    },
    data: cuerpo,
  });
  const texto = await respuesta.text();
  return { estado: respuesta.status(), cuerpo: texto ? JSON.parse(texto) : null };
}

/** Como `llamar`, pero exige un 2xx. */
export async function llamarOk(request, metodo, ruta, opciones) {
  const { estado, cuerpo } = await llamar(request, metodo, ruta, opciones);
  assert.ok(
    estado >= 200 && estado < 300,
    `${metodo} ${ruta} respondió ${estado}: ${JSON.stringify(cuerpo)}`,
  );
  return cuerpo;
}

export function nacimientoHaceAnios(anios, meses = 2) {
  const fecha = new Date();
  fecha.setFullYear(fecha.getFullYear() - anios);
  fecha.setMonth(fecha.getMonth() - meses);
  return fecha.toISOString().slice(0, 10);
}

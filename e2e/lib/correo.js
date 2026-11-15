import { MAILPIT } from './entorno.js';

const pausa = (ms) => new Promise((resolver) => setTimeout(resolver, ms));

/** Espera (hasta `segundos`) un correo para `destinatario` cuyo asunto cumpla `asunto`; devuelve el mensaje completo. */
export async function esperarCorreo(destinatario, asunto = /./, segundos = 60) {
  const limite = Date.now() + segundos * 1000;
  while (Date.now() < limite) {
    const { messages = [] } = await (
      await fetch(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:${destinatario}`)}`)
    ).json();
    const buscado = messages.find((m) => asunto.test(m.Subject));
    if (buscado) return (await fetch(`${MAILPIT}/api/v1/message/${buscado.ID}`)).json();
    await pausa(500);
  }
  throw new Error(`No llegó a ${destinatario} un correo con asunto ${asunto} en ${segundos} s`);
}

/** Código de activación (XXXX-XXXX) del último correo de invitación para `destinatario`. */
export async function codigoDeActivacion(destinatario) {
  const correo = await esperarCorreo(destinatario, /invit|aplicaci|NutriSaaS/i);
  const codigo = correo.HTML.match(/[A-HJKMNP-Z2-9]{4}-[A-HJKMNP-Z2-9]{4}/)?.[0];
  if (!codigo) throw new Error('El correo de invitación no trae el código de activación');
  return codigo;
}

export async function correosPara(destinatario) {
  const { messages = [] } = await (
    await fetch(`${MAILPIT}/api/v1/search?query=${encodeURIComponent(`to:${destinatario}`)}`)
  ).json();
  return messages;
}

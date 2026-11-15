# Guion del moderador

Lee las frases tal cual (entre comillas) para que todos los participantes reciban lo mismo.

## Antes de que llegue (15 min)

1. `usabilidad/levantar.sh` (una vez por ronda) y comprobar `http://localhost:5174` y `http://localhost:8026`.
2. `node usabilidad/preparar-sesion.mjs <nutriologa|paciente> Pn` según el rol. Anotar la cuenta que imprime.
3. Imprimir (o tener a la mano): consentimiento, tarjetas, SUS y hoja de registro con el código **Pn**.
4. Paciente: abrir la app en el teléfono (Expo Go) y confirmar que carga el login. Tener Mailpit listo en la computadora.
5. Cronómetro en cero, cuenta de la nutrióloga abierta en una ventana **nueva y sin historial**.

## Bienvenida (5 min)

> «Gracias por ayudarnos. Estamos probando un sistema para ver **si es fácil de usar**. **No te estoy evaluando a ti**: si
> algo no se entiende o te cuesta trabajo, la falla es del sistema, y eso es justo lo que necesitamos saber. Sé muy franco/a;
> no me vas a ofender. Todo lo que verás son **datos inventados**: la clínica NutriSalud no existe.»

> «Te voy a pedir que leas y firmes esta hoja. Puedes parar en cualquier momento.» → consentimiento firmado, código **Pn**.

Preguntas previas (anotar en la hoja): ¿Tienes relación con la nutrición (estudias, trabajas, has llevado un plan)? ¿Has usado
antes apps de agenda, salud o alimentación? ¿Qué teléfono usas (solo paciente)?

## Pensar en voz alta (3 min)

> «Mientras trabajas, di en voz alta lo que ves, lo que buscas, lo que esperas que pase y lo que te confunde. Por ejemplo, si
> vas a comprar un boleto de autobús por internet: *“busco dónde dice ‘comprar’… veo este botón… creo que me llevará a elegir
> el asiento…”*. Practiquemos: **cuéntame cómo cambiarías la hora de una alarma en tu teléfono.**»

Corrige solo lo necesario («sigue diciéndome qué piensas»). Cuando ya lo haga, continúa.

## Tareas (22 min)

Para cada tarea:

1. Entrega la tarjeta: «Lee la tarea en voz alta, y cuando digas “empiezo” arranco el cronómetro.»
2. Observa en silencio. Anota el tiempo, los **errores** (acciones equivocadas) y frases textuales.
3. Si calla más de 15 s: «¿Qué estás pensando?». Si pregunta cómo se hace: «¿Cómo lo buscarías tú?» o «¿Qué esperarías?».
4. **Pista** solo tras 2 min sin avanzar o si la pide dos veces → marcar **ayuda**. A los **5 min**: «Gracias, lo dejamos aquí» → **fracaso**.
5. Al terminar la tarea, **no la comentes**. Pasa a la siguiente («Pasemos a la siguiente»).

**Paciente:** tras P1, en otra ventana, correr `node usabilidad/preparar-sesion.mjs activada Pn` (el participante sigue en P2).
**N6 y P2/P4/P5** terminan cuando el participante *dice* la respuesta; compárala con la tabla de éxito del protocolo.

## Cuestionario SUS (5 min)

> «Ahora te pido que respondas estas 10 frases sobre el sistema, tú solo/a. Marca lo primero que sientas; no lo pienses mucho.»

Sin ayuda. Si pregunta qué significa una palabra, léela de nuevo sin explicar.

## Cierre (5 min)

Pregunta abierta, una a la vez; anota las palabras exactas:

1. «¿Qué fue lo **mejor** del sistema?»
2. «¿Qué fue lo **más difícil o confuso**?»
3. «¿Lo **usarías** (o recomendarías) en una consulta real? ¿Qué le cambiarías primero?»

> «Muchas gracias; nos ayudaste muchísimo. Tus datos no se guardan con tu nombre.»

## Al terminar la sesión (5 min)

- Completar la hoja de registro mientras la sesión está fresca.
- Pasar los números de la hoja a `usabilidad/resultados/*.csv`.
- No preparar otra sesión con la **misma** cuenta: usar un código nuevo (`Pn+1`).
- Al terminar la ronda completa: `usabilidad/bajar.sh` (borra la base de datos ficticia).

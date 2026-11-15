# Protocolo de pruebas de usabilidad (HU-31)

> **Aviso importante.** La clínica «NutriSalud» es **ficticia**: no hay clínica piloto real. Los participantes
> **representan** un rol (nutrióloga o paciente) y trabajan con **datos inventados**. Los resultados indican si el
> producto es comprensible y fácil de usar para personas parecidas a los usuarios, pero **no** validan su uso en una
> consulta real. Esto se dice a cada participante y se repite en el informe final.

## 1. Objetivo

Medir qué tan fácil de usar es NutriSaaS en sus dos caras y encontrar los problemas que impiden o retrasan completar las
tareas principales:

- **Web de la nutrióloga:** registrar pacientes, agendar, consultar, crear y activar planes, invitar a la app, entender su
  suscripción.
- **App móvil del paciente:** activar la cuenta, ver el menú del día, registrar el peso, ver el progreso y los avisos.

**Preguntas de la prueba**

1. ¿Cuántas de las tareas se completan sin ayuda y en cuánto tiempo?
2. ¿Dónde se equivocan o se detienen las personas, y por qué?
3. ¿Qué tan usable perciben el sistema (SUS)?
4. ¿Qué problemas son graves (severidad 3 o 4) y deben corregirse antes de la versión 1.0.0?

## 2. Participantes

| Rol | Mínimo | Perfil |
|---|---|---|
| Nutrióloga | **3** | Compañeras o compañeros, o personas ajenas al desarrollo, de preferencia con alguna relación con nutrición (estudiantes de nutrición, nutriólogas, personas que hayan llevado un plan con un nutriólogo). Nunca quien programó la pantalla que se va a probar. |
| Paciente | **3** | Personas ajenas al desarrollo, con teléfono propio, que no conozcan la app. No se exige conocimiento de nutrición. |

- Se asigna un código (**P1, P2, …**) y solo ese código aparece en las hojas y en los resultados. **Los nombres reales no se
  guardan ni se publican.**
- Con tres participantes por rol se detectan los problemas más frecuentes, no todos; con cinco se encuentra una proporción
  mucho mayor (Nielsen). Si hay tiempo, conviene ampliar a cinco.
- Una persona puede hacer los dos roles solo si hay varios días entre una y otra sesión; en ese caso los resultados se
  cuentan como participantes distintos y se anota.

## 3. Consentimiento y protección de datos

- Cada participante lee y firma el [consentimiento](consentimiento.md) (impreso). Se le dice que puede parar cuando quiera.
- **Solo datos ficticios.** El participante nunca captura datos personales reales: las tarjetas de tarea traen los datos de
  la paciente inventada y el correo de la sesión es `pN-…@usabilidad.test`.
- No se graba audio ni video, salvo que el participante lo autorice por escrito; si se graba, se borra al terminar el
  análisis. No se toman capturas con su rostro.
- Al terminar la ronda se ejecuta `usabilidad/bajar.sh`, que **borra la base de datos** de la sesión.

## 4. Ambiente y materiales

**Ambiente:** el stack de usabilidad (perfil de desarrollo con alimentos de ejemplo, con las correcciones de la rama
`develop`), en la computadora del moderador.

```bash
usabilidad/levantar.sh            # web http://localhost:5174 · API :8083 · correos (Mailpit) http://localhost:8026
node usabilidad/preparar-sesion.mjs nutriologa P1     # una por participante-nutrióloga (cuenta, plantilla y 2 pacientes)
node usabilidad/preparar-sesion.mjs paciente  P2      # una por participante-paciente (plan activo e invitación enviada)
```

- **Nutrióloga:** navegador de la computadora del moderador (pantalla de 1280 px o más), la cuenta que imprime el script.
- **Paciente:** su propio teléfono con **Expo Go** (iPhone o Android), con el servidor de la app apuntando a la IP de la
  computadora del moderador: `cd nutrisaas-mobile && EXPO_PUBLIC_API_URL=http://<IP>:8083 npx expo start`; ambos en la misma
  red Wi-Fi. Si el teléfono no puede, se usa el del moderador. El correo de invitación **lo muestra el moderador** en
  Mailpit (`http://localhost:8026`) porque la cuenta de correo es ficticia.
- Materiales impresos: consentimiento, [tarjetas de tarea](tarjetas-de-tarea.md), [SUS](sus.md) y
  [hoja de registro](hoja-de-registro.md) (todo junto en `materiales-imprimibles.html` / `.pdf`). Cronómetro (el del
  teléfono del moderador sirve).
- **Una persona observa y toma notas; otra modera** (si hay una sola, modera y anota).

## 5. Estructura de una sesión (≈ 40 minutos)

| Minutos | Qué | Quién |
|---|---|---|
| 0–5 | Bienvenida, explicar que se prueba el sistema y no a la persona, consentimiento, preguntas previas | Moderador |
| 5–8 | Práctica de **pensar en voz alta** con un ejemplo ajeno al sistema | Moderador |
| 8–30 | Las tareas, una por una (tarjeta leída por el participante) | Participante |
| 30–35 | Cuestionario **SUS** (en papel, solo) | Participante |
| 35–40 | Cierre: 3 preguntas abiertas y agradecimiento | Moderador |

El detalle y las frases están en el [guion del moderador](guion-del-moderador.md).

## 6. Método: pensar en voz alta

Se pide al participante que diga en voz alta lo que ve, busca, espera y duda mientras trabaja. El moderador **no explica ni
guía**; solo recuerda «¿qué estás pensando?» si el participante se queda callado más de 15 segundos. Reglas:

- No responder preguntas sobre cómo se hace («¿dónde debería hacer clic?» → «¿dónde lo buscarías tú?»).
- No reaccionar a aciertos ni a errores (sin gestos ni «muy bien»).
- Una **pista** se da solo tras 2 minutos sin avanzar o si el participante la pide dos veces, y la tarea se marca **«ayuda»**.
- A los **5 minutos** sin terminar se detiene la tarea y se marca **«fracaso»**.

## 7. Tareas

Cada tarea tiene una tarjeta con el escenario, los datos y la meta; el criterio de éxito **no** se le muestra.

### Nutrióloga (web)

| # | Tarea | Éxito cuando… |
|---|---|---|
| N1 | Registrar un paciente nuevo con sus datos básicos | La paciente aparece en la lista de Pacientes con nombre, fecha de nacimiento y sexo correctos, y con el consentimiento confirmado |
| N2 | Agendar una cita para el jueves a las 10:00 | La cita queda en el calendario el jueves de esa semana a las 10:00 (no otro día ni otra hora) |
| N3 | Registrar una consulta con peso y cintura | La consulta aparece en el expediente con el peso y la cintura de la tarjeta |
| N4 | Crear un plan de 1,600 kcal a partir de una plantilla y activarlo | Existe un plan **activo o programado** de la paciente con 1,600 kcal, creado desde «Reducción 1,600 kcal» |
| N5 | Invitar al paciente a la app | La tarjeta «Aplicación móvil» de la paciente dice «Invitación pendiente» |
| N6 | Encontrar cuándo vence su suscripción y cómo pagar | Dice en voz alta la fecha de vencimiento **y** el método de pago (las instrucciones de «¿Cómo pagar?») |

### Paciente (app móvil)

| # | Tarea | Éxito cuando… |
|---|---|---|
| P1 | Activar su cuenta con el código del correo | Crea su contraseña y llega a la pantalla de Inicio con su sesión |
| P2 | Encontrar qué desayuna hoy | Dice los alimentos del desayuno de hoy: **Huevo entero, Papaya picada y Tortilla de maíz** |
| P3 | Registrar su peso de hoy (70.8 kg) | El peso de hoy queda guardado y aparece en Progreso |
| P4 | Ver cuánto ha bajado en el último mes | Dice que bajó **unos 2.2 kg** (73.0 → 70.8), con la vista «1 mes» |
| P5 | Revisar el aviso más reciente | Abre Avisos y lee el más reciente: **«Tu cita es el jueves»** |

Después de **P1** el moderador corre `node usabilidad/preparar-sesion.mjs activada P2` (unos 2 s, sin que el participante
lo note) para sembrar el progreso y los avisos que usan P3 a P5.

## 8. Métricas

| Métrica | Cómo se mide | Cómo se calcula |
|---|---|---|
| **Éxito por tarea** | El observador marca *éxito* (sin ayuda), *ayuda* o *fracaso* según el criterio | Tasa de éxito = éxitos sin ayuda ÷ intentos; se informa aparte el éxito con ayuda y el fracaso |
| **Tiempo por tarea** | Cronómetro: desde que el participante empieza hasta que dice «terminé» o logra la meta | Media del tiempo de las tareas terminadas (éxito y ayuda) |
| **Errores** | Conteo de acciones equivocadas (clic en lugar equivocado, dato mal capturado, volver atrás por no encontrar algo) | Media de errores por tarea |
| **SUS** | Cuestionario de 10 preguntas al final | `node usabilidad/sus.mjs`: impares = respuesta − 1, pares = 5 − respuesta, suma × 2.5 (0–100); se interpreta con la escala de Bangor y se promedia por rol |

Referencia para leer los resultados (no son umbrales de aprobación): tasa de éxito de una tarea menor a ~80 % o varios
fracasos señalan un problema a revisar; SUS promedio por debajo de 68 se considera inferior al promedio de la industria.

## 9. Problemas y severidad (escala de Nielsen)

Cada problema observado se anota con la tarea, lo que ocurrió, cuántos participantes lo sufrieron y su **severidad 0–4**:

| Nivel | Significado |
|---|---|
| 0 | No es un problema de usabilidad |
| 1 | Cosmético: solo se corrige si sobra tiempo |
| 2 | Menor: baja prioridad |
| 3 | **Mayor: importante corregirlo; alta prioridad** |
| 4 | **Catastrófico: imperativo corregirlo antes de publicar** |

Se corrigen **los de severidad 3 y 4**, cada uno en su rama `fix/…` con su PR. La severidad combina frecuencia (cuántos
participantes), impacto (si impide o solo retrasa la tarea) y persistencia (si se supera una vez descubierto).

## 10. Después de las sesiones

1. Pasar las hojas a `usabilidad/resultados/tareas.csv` y `usabilidad/resultados/sus.csv` (plantillas en `usabilidad/plantillas/`).
2. `cd usabilidad && npm run sus && npm run tareas` (SUS por participante y promedio con la escala de Bangor; éxito y tiempo por tarea).
3. Lista de problemas con severidad (usar la [plantilla](plantilla-problemas.md)).
4. Corregir los de severidad 3 y 4, con PR y prueba.
5. Guardar `resultados.md` **sin nombres reales** (solo P1, P2, …).

## 11. Limitaciones

- La clínica y los pacientes son ficticios; los participantes actúan un rol y conocen el contexto de «prueba».
- Pocos participantes (3 por rol): sirve para encontrar problemas, no para estadística; los promedios del SUS tienen mucha
  variación con tan pocas personas.
- Participantes cercanos al equipo pueden ser indulgentes; se les pide franqueza expresamente.
- La app se prueba con **Expo Go** (no con la app instalada) y por Wi-Fi local; el push no forma parte de la prueba.
- La comparación de los resultados entre roles no es válida: las tareas y los instrumentos son distintos.

## 12. Referencias

- Brooke, J. (1996). *SUS: a quick and dirty usability scale.*
- Bangor, A., Kortum, P. y Miller, J. (2008, 2009). *An empirical evaluation of the System Usability Scale* y *Determining what individual SUS scores mean* (escala adjetival).
- Nielsen, J. (1994). *Severity ratings for usability problems* y *Estimating the number of subjects needed for a thinking aloud test*.

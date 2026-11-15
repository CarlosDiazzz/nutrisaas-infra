# Cuestionario SUS (System Usability Scale)

**Código del participante:** P____  ·  **Rol:** ☐ Nutrióloga ☐ Paciente  ·  **Fecha:** ____ / ____ / ________

Marca **una** casilla por frase: **1** = totalmente en desacuerdo … **5** = totalmente de acuerdo. Responde lo primero que sientas.
(En la versión para pacientes, «el sistema» es «la aplicación».)

| # | Frase | 1 | 2 | 3 | 4 | 5 |
|---|---|:-:|:-:|:-:|:-:|:-:|
| 1 | Creo que me gustaría usar este sistema con frecuencia. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 2 | Encontré el sistema innecesariamente complejo. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 3 | Pensé que el sistema era fácil de usar. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 4 | Creo que necesitaría el apoyo de una persona con conocimientos técnicos para poder usar este sistema. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 5 | Encontré que las diversas funciones de este sistema estaban bien integradas. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 6 | Pensé que había demasiada inconsistencia en este sistema. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 7 | Imagino que la mayoría de las personas aprenderían a usar este sistema muy rápidamente. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 8 | Encontré el sistema muy incómodo de usar. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 9 | Me sentí muy seguro/a usando el sistema. | ☐ | ☐ | ☐ | ☐ | ☐ |
| 10 | Necesité aprender muchas cosas antes de poder empezar a usar este sistema. | ☐ | ☐ | ☐ | ☐ | ☐ |

## Cómo se calcula (para quien captura los resultados)

- Ítems **impares** (1, 3, 5, 7, 9): contribución = respuesta − 1.
- Ítems **pares** (2, 4, 6, 8, 10): contribución = 5 − respuesta.
- **SUS = suma de las 10 contribuciones × 2.5** (de 0 a 100).

`node usabilidad/sus.mjs usabilidad/resultados/sus.csv` lo calcula por participante y el promedio por rol, y lo interpreta con
la escala adjetival de Bangor (peor imaginable, pésimo, malo, aceptable, bueno, excelente, mejor imaginable) y los rangos de
aceptabilidad (< 50 no aceptable, 50–70 marginal, ≥ 70 aceptable). Un SUS promedio de ≈ 68 se considera el promedio de la
industria.

*Traducción al español basada en la versión usada en la literatura hispanohablante del SUS (Brooke, 1996); la frase 4 usa
«persona con conocimientos técnicos» en lugar de «técnico».*

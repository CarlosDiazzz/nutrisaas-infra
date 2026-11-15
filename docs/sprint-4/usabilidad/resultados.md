# Resultados de las pruebas de usabilidad

> **Estado: PENDIENTE.** Las sesiones con participantes **no se han realizado**; las conduce el equipo (≥ 3 personas en el rol de nutrióloga y ≥ 3 en el de paciente). La clínica «NutriSalud» es **ficticia**: los participantes representan los roles y trabajan con datos inventados.

Los materiales y las herramientas están listos: [protocolo](protocolo.md), [guion del moderador](guion-del-moderador.md), [tarjetas de tarea](tarjetas-de-tarea.md), [SUS](sus.md), [hoja de registro](hoja-de-registro.md), [plantilla de problemas](plantilla-problemas.md) y, en `nutrisaas-infra/usabilidad/`, `levantar.sh`, `preparar-sesion.mjs`, `sus.mjs` y `analizar.mjs`.

Cuando el equipo entregue las hojas y las respuestas del SUS (con los códigos P1, P2, …, **sin nombres reales**), este archivo se completa con:

| Apartado | Contenido | Cómo se obtiene |
|---|---|---|
| 1. Participantes | Cuántos por rol y su perfil (sin datos personales) | Hojas de registro |
| 2. SUS | Puntaje por participante, promedio por rol y general, con la escala de Bangor | `cd usabilidad && npm run sus` |
| 3. Tareas | Tasa de éxito, éxito con ayuda, fracaso, tiempo medio y errores medios por tarea | `cd usabilidad && npm run tareas` |
| 4. Problemas | Lista con severidad de Nielsen (0 a 4) y cuántos participantes lo sufrieron | [Plantilla](plantilla-problemas.md) |
| 5. Correcciones | Los problemas de severidad 3 y 4, cada uno con su rama `fix/…` y su PR | Ramas y PR |
| 6. Limitaciones | Pocos participantes, participantes cercanos al equipo, clínica ficticia | [Protocolo, sección 11](protocolo.md) |

| Dato | Valor |
|---|---|
| Fechas de las sesiones | `[COMPLETAR]` |
| Participantes (nutrióloga / paciente) | `[COMPLETAR]` |
| SUS promedio (nutrióloga / paciente / general) | `[COMPLETAR]` |
| Problemas de severidad 3 y 4 | `[COMPLETAR]` |

# Sprint 1 — Agenda y expediente clínico

Material del Capítulo IV: [codificación](codificacion.md), [pruebas de aceptación](pruebas-aceptacion.md), [pruebas automatizadas](pruebas-automatizadas.md) y [capturas](capturas/) de las 13 pantallas (1280×760).

## Velocidad
| Historia | Puntos | Estado |
|---|---|---|
| HU-05, HU-06 | 5 + 5 | Completadas |
| HU-07, HU-08 | 3 + 3 | Completadas |
| HU-09, HU-10 | 5 + 5 | Completadas |
| HU-11 | 8 | Completada |
| HU-12 | 5 | Completada |
| HU-13 | 3 | Completada |
| **Total** | **42 de 42** | HU-02 (modelo de datos) integrada además |

## Decisiones tomadas
- El empalme de citas es **por nutriólogo** (lo pide el prompt del Sprint); la validación de HU-11 habla del consultorio. Dos nutriólogos del mismo consultorio pueden atender a la misma hora.
- La bitácora no guarda la IP: solo ids.
- Los errores de base de datos solo registran el SQLSTATE y el nombre de la restricción; el mensaje de PostgreSQL incluye valores del renglón.
- El puerto de la base (`DB_PORT`, 5432 por defecto) está en `127.0.0.1` y solo en `docker-compose.local.yml`.
- Etiqueta «Nutriólogo(a)»: el modelo no guarda el género.
- Quitar una alergia es un borrado físico (la tabla no tiene columna de baja).

## Diferencias visuales que no se resolvieron
- Listado de pacientes: la maqueta muestra «1–6 de 48» con 8 páginas; con la regla de 10 por página son 5.
- El selector de zona horaria usa el desplegable nativo.
- Expediente: la tarjeta «Próxima cita» de la maqueta no está implementada.
- Correo: se captura el recordatorio real (fecha de hoy y datos de ejemplo), no el texto de la maqueta.

## Deuda técnica
- Búsqueda de pacientes sensible a acentos: requiere una migración con `unaccent` y un índice nuevo (HU-08).
- «Próxima cita» en el expediente (HU-09/HU-11): el API ya admite `GET /api/citas?pacienteId=`.
- La edición de citas no valida contra el horario de atención del consultorio (HU-11/HU-13).
- Sin pruebas del backend para ADMIN y PACIENTE: el login solo admite NUTRIOLOGO (HU-06).
- Flyway 11.7 avisa que PostgreSQL 18 no está probado oficialmente.
- Pendiente del equipo: preguntas abiertas de la sección 12 del análisis del modelo.

## Riesgos para el Sprint 2
- Los cálculos nutricionales necesitan el factor de actividad que usa la clínica (pregunta 3 del análisis).
- El catálogo SMAE requiere revisar derechos de uso antes de cargarlo.
- El build del backend en Docker depende de la red (descarga de Maven); conviene usar caché en CI.
- Fijar la versión de la imagen de Mailpit y de Postgres en producción.

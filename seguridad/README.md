# Seguridad: OWASP ZAP (HU-31)

`./zap.sh` corre dos pasadas **pasivas** contra el stack de PRUEBAS (`e2e/levantar.sh`), nunca contra producción real: el
baseline de la web y el escaneo de la API con `openapi.json` (exportado del perfil de desarrollo, donde Swagger está activo; en
producción está desactivado). Informes en `reportes/AAAA-MM-DD_HHMMSS/` (HTML, JSON y Markdown).

La clasificación de los hallazgos (corregido, aceptado o falso positivo) está en
`../docs/sprint-4/pruebas/rendimiento-seguridad-accesibilidad.md`. Los informes `2026-11-15_124308` (antes) y `2026-11-15_125444`
(después de añadir las cabeceras COOP y CORP) se conservan.

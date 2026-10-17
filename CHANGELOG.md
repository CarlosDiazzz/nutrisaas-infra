# Changelog — NutriSaaS Infra

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). Las versiones siguen las iteraciones (Sprint) del proyecto.

## [0.2.0] — 2026-10-16 · Sprint 2: cálculos nutricionales y planes de alimentación

### Agregado
- Variables `FDC_API_KEY` y `OFF_CONTACTO` (importar alimentos de USDA y Open Food Facts) en `docker-compose.yml` y `.env.example`.
- Migración `V2_2__alimentos_importados.sql` copiada a `docs/modelo-datos/migraciones/`, DBML actualizado y sección 8.1 del análisis de normalización (catálogo global más extensiones por consultorio).
- Documentación del Sprint en `docs/sprint-2/`: README con cambios de alcance, codificación, pruebas de aceptación PA-14 a PA-22, pruebas automatizadas, retrospectiva, diagramas (clases y secuencia) y capturas reales con su comparación contra el diseño.

### Cambiado
- `docs/modelo-datos/pruebas/ejecutar_pruebas.sh` aplica también las migraciones `V2_x`.

## [0.1.0] — 2026-10-11 · Sprint 1 (incluido en este primer lanzamiento a `main`)

### Agregado
- Docker Compose de desarrollo (`docker-compose.local.yml` con Mailpit), `BACKEND_PORT` configurable y modelo de datos (`docs/modelo-datos`, HU-02).

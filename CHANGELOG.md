# Changelog — NutriSaaS Infra

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/). Las versiones siguen las iteraciones (Sprint) del proyecto.

## [0.3.0] — 2026-10-19 · Sprint 3: aplicación móvil del paciente

### Agregado
- Documentación del Sprint en `docs/sprint-3/`: README, codificación, pruebas de aceptación PA-23 a PA-28, pruebas automatizadas, retrospectiva y diagramas (clases de invitaciones y notificaciones, secuencias de activar cuenta y de push al activar un plan, navegación de la app).
- `docs/movil.md`: guía de la app (Expo Go, IP de la computadora) y del push con Expo (development build, FCM V1 y prueba de punta a punta).
- Scripts de demostración: `sembrar-demo-movil.sh`, `sembrar-progreso-demo.sh` y `sembrar-avisos-demo.sh`.
- Variables `EXPO_ACCESS_TOKEN` y `PROGRESO_SEMANAL_CRON` en `docker-compose.yml` y `.env.example`; el backend escucha en `0.0.0.0` para el teléfono.
- Migraciones `V2_3`, `V3` y `V3_1` copiadas a `docs/modelo-datos/migraciones/` y DBML actualizado.
- Plantilla de pull request.
- Capturas de HU-23 y HU-27 en `docs/sprint-3/capturas/`.

### Pendiente
- Capturas del teléfono y su comparación con el diseño; prueba real del push.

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

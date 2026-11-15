# Carga con k6 (HU-31)

Escenario de 50 usuarios virtuales (30 nutriólogos y 20 pacientes en la app), rampa de 30 s y 5 min a 50 VU, con umbrales
p95 < 500 ms y errores < 1 %. Se corre sobre el stack de PRUEBAS (`e2e/levantar.sh`), nunca contra producción real.

```bash
e2e/levantar.sh               # stack de pruebas (https://localhost:8553)
node carga/preparar.mjs       # 6 consultorios, 120 pacientes, 24 cuentas móviles con plan activo → carga/datos.json
carga/ejecutar.sh             # 5 min; o carga/ejecutar.sh 20s para una prueba rápida
e2e/bajar.sh
```

Cada corrida guarda en `reportes/AAAA-MM-DD_HHMMSS/`: `consola.txt` (informe de k6), `resumen.json` y `maquina.txt` (CPU,
memoria, sistema, versiones y uso de recursos de cada contenedor). Resultados y análisis:
`../docs/sprint-4/pruebas/rendimiento-seguridad-accesibilidad.md`.

Los reportes conservados cuentan la historia: `2026-11-15_112144` (antes del arreglo del login: 30 s de espera y 78 % de errores
en el login), `2026-11-15_122641` (con el arreglo pero con una ráfaga irreal de 30 sesiones de la misma cuenta) y
`2026-11-15_123357` (escenario realista: todos los umbrales pasan).

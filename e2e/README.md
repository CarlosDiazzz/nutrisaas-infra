# Regresión de extremo a extremo (HU-31)

`tests/regresion.spec.js` recorre el flujo principal de los cuatro Sprints contra **el stack de producción levantado en
local** (Caddy con HTTPS, backend con el perfil `prod`, PostgreSQL, respaldos y Mailpit). Es una historia encadenada de
12 pasos (registro → Ana → cita y recordatorio → consulta → requerimiento → alimento y plan con PDF → invitación y app
móvil → progreso → administrador registra un pago → consultorio vencido en solo lectura → renovación).

La web se maneja con el navegador; la app móvil, con las **mismas peticiones HTTP** que envía la app (no hay emulador).
El único atajo fuera de la interfaz y la API es `lib/bd.js`: un `UPDATE` en la base de PRUEBAS para «viajar en el
tiempo» (que un periodo ya haya vencido).

## Uso

```bash
cd e2e
npm ci && npx playwright install chromium    # una vez
./levantar.sh                                # construye y levanta el stack (proyecto nutrisaas-e2e, :8553 y Mailpit :8026)
npx playwright test                          # ~30 s
npx playwright show-report informe           # informe HTML
./bajar.sh                                   # apaga y borra la base de pruebas y .env.e2e
```

`levantar.sh` genera `e2e/.env.e2e` con secretos aleatorios de usar y tirar (no se sube; lo ignora `.gitignore`).
Necesita Docker y los repos `nutrisaas-backend` y `nutrisaas-web` como carpetas hermanas de `nutrisaas-infra`.

## CI

`.github/workflows/e2e.yml` hace lo mismo en el runner. Los repos del backend y la web son privados, así que necesita el
secret `REPOS_TOKEN` (token de grano fino con lectura de *Contents* en ambos); sin él avisa y no corre la suite.

## Notas

- El catálogo global de alimentos **solo existe en desarrollo**: en producción llega vacío y cada consultorio importa o
  captura los suyos. Por eso el paso 6a captura «Tortilla de maíz» antes de armar el menú.
- `MAIL_REMITENTE` es solo la dirección (el backend antepone el nombre del consultorio).

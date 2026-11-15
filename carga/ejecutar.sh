#!/usr/bin/env bash
# Carga con k6 (en Docker) contra el stack de PRUEBAS de e2e/levantar.sh. Guarda el reporte y la máquina en carga/reportes/.
#   carga/ejecutar.sh [DURACION]      p. ej. 20s para una prueba rápida (por defecto 5m)
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DURACION="${1:-5m}"
SELLO="$(date +%Y-%m-%d_%H%M%S)"
SALIDA="$AQUI/reportes/$SELLO"
K6_IMAGEN="grafana/k6:2.4.0"
[[ -f "$AQUI/datos.json" ]] || { echo "Falta carga/datos.json: corre antes node carga/preparar.mjs" >&2; exit 1; }
mkdir -p "$SALIDA"

{
  echo "Fecha: $(date -Is)"
  echo "CPU: $(LC_ALL=C lscpu | awk -F: '/Model name/ {gsub(/^ +/,"",$2); print $2}') · $(nproc) hilos"
  echo "Memoria: $(free -h | awk '/Mem:/ {print $2" totales, "$7" disponibles al empezar"}')"
  echo "Sistema: $(uname -sr) · $(. /etc/os-release && echo "$PRETTY_NAME")"
  echo "Docker: $(docker --version)"
  echo "k6: $K6_IMAGEN · escenario: 30 nutriólogos (6 cuentas) + 20 pacientes (24 cuentas) = 50 VU; rampa de 30 s y $DURACION a 50 VU"
  echo "Nota: k6, el stack (Caddy, backend, PostgreSQL) y el navegador comparten ESTA máquina; en un servidor real el generador de carga iría aparte."
  docker stats --no-stream --format 'Contenedor {{.Name}}: CPU {{.CPUPerc}}, memoria {{.MemUsage}}' | grep nutrisaas-e2e || true
} > "$SALIDA/maquina.txt"

set +e
docker run --rm --network host -v "$AQUI":/carga -w /carga -e DURACION="$DURACION" "$K6_IMAGEN" run \
  --summary-export "/carga/reportes/$SELLO/resumen.json" /carga/escenario.js 2>&1 | tee "$SALIDA/consola.txt"
estado=${PIPESTATUS[0]}
set -e
{
  echo "--- Uso de recursos al terminar ---"
  docker stats --no-stream --format 'Contenedor {{.Name}}: CPU {{.CPUPerc}}, memoria {{.MemUsage}}' | grep nutrisaas-e2e || true
} >> "$SALIDA/maquina.txt"
echo "Reporte en $SALIDA (código de salida de k6: $estado)"
exit "$estado"

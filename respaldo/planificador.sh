#!/bin/sh
# Planificador sencillo: espera hasta las HORA_RESPALDO (03:00, hora de México) y ejecuta respaldar.sh cada día.
# Si un respaldo falla, el error queda en el registro y en el monitoreo, y se reintenta al día siguiente.
set -u
HORA="${HORA_RESPALDO:-03:00}"
while :; do
  ahora=$(date +%s)
  objetivo=$(date -d "$(date +%Y-%m-%d) $HORA" +%s)
  [ "$objetivo" -gt "$ahora" ] || objetivo=$(date -d "@$(( objetivo + 86400 ))" +%s)
  echo "Próximo respaldo: $(date -d "@$objetivo" '+%Y-%m-%d %H:%M %Z')"
  sleep $(( objetivo - ahora ))
  respaldar.sh || echo "El respaldo falló (código $?)" >&2
  sleep 61
done

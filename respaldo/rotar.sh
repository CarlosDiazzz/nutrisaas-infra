#!/bin/sh
# Rotación 7 diarios / 4 semanales / 6 mensuales.
# Lee de la entrada estándar nombres como nutrisaas-AAAAMMDD-HHMMSS.dump.age (uno por línea) y escribe los que
# SOBRAN (los que hay que borrar). Solo mira los nombres, así que se prueba con fechas simuladas.
# Se conserva el respaldo MÁS RECIENTE de cada uno de los últimos 7 días, 4 semanas y 6 meses que tengan respaldo.
# Variables: DIARIOS=7 SEMANALES=4 MENSUALES=6
set -eu
DIARIOS="${DIARIOS:-7}"; SEMANALES="${SEMANALES:-4}"; MENSUALES="${MENSUALES:-6}"

# nombre -> "AAAAMMDD semana-ISO AAAAMM nombre"
ordenados=$(grep -E '^nutrisaas-[0-9]{8}-[0-9]{6}\.dump\.age$' | sort -r)
[ -n "$ordenados" ] || exit 0

claves=$(printf '%s\n' "$ordenados" | while read -r n; do
  d=$(printf '%s' "$n" | cut -c11-18)
  s=$(date -u -d "$(printf "%s" "$d" | cut -c1-4)-$(printf "%s" "$d" | cut -c5-6)-$(printf "%s" "$d" | cut -c7-8)" +%G-%V)
  printf '%s %s %s %s\n' "$d" "$s" "$(printf '%s' "$d" | cut -c1-6)" "$n"
done)

# El primero (más reciente) de cada periodo distinto, hasta el límite.
conservar=$(
  {
    printf '%s\n' "$claves" | awk -v max="$DIARIOS"    '!v[$1]++ && ++c<=max {print $4}'
    printf '%s\n' "$claves" | awk -v max="$SEMANALES"  '!v[$2]++ && ++c<=max {print $4}'
    printf '%s\n' "$claves" | awk -v max="$MENSUALES"  '!v[$3]++ && ++c<=max {print $4}'
  } | sort -u)

printf '%s\n' "$ordenados" | while read -r n; do
  printf '%s\n' "$conservar" | grep -qx "$n" || printf '%s\n' "$n"
done
exit 0

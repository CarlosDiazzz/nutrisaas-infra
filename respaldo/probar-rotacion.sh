#!/bin/sh
# Pruebas de la lógica de retención con fechas simuladas (no toca ningún respaldo real).
#   docker run --rm --entrypoint probar-rotacion.sh nutrisaas-respaldo:local
set -u
fallos=0
ok()  { echo "  ✓ $1"; }
mal() { echo "  ✗ $1"; fallos=$((fallos+1)); }
nombre() { printf 'nutrisaas-%s-030000.dump.age\n' "$1"; }
# dias_atras <hoy AAAA-MM-DD> <n> -> AAAAMMDD
atras() { date -u -d "$(date -u -d "$1" +%s) seconds ago $2 days ago" +%Y%m%d 2>/dev/null || date -u -d "@$(( $(date -u -d "$1" +%s) - $2*86400 ))" +%Y%m%d; }
conservados() { # recibe la lista por stdin y devuelve los que se conservan
  todos=$(cat); borrar=$(printf '%s\n' "$todos" | rotar.sh)
  printf '%s\n' "$todos" | while read -r n; do printf '%s\n' "$borrar" | grep -qx "$n" || echo "$n"; done
}

echo "1) Un respaldo diario durante 400 días"
hoy=2026-11-10
lista=$(i=0; while [ $i -lt 400 ]; do nombre "$(atras $hoy $i)"; i=$((i+1)); done)
cons=$(printf '%s\n' "$lista" | conservados)
n=$(printf '%s\n' "$cons" | wc -l)
# 7 días + hasta 4 semanas + hasta 6 meses, con solapamiento: entre 11 y 17 archivos.
[ "$n" -ge 11 ] && [ "$n" -le 17 ] && ok "se conservan $n de 400 (entre 11 y 17)" || mal "se conservan $n de 400"
for i in 0 1 2 3 4 5 6; do
  printf '%s\n' "$cons" | grep -qx "$(nombre "$(atras $hoy $i)")" && : || mal "falta el diario de hace $i días"
done
ok "los 7 diarios más recientes están"
printf '%s\n' "$cons" | grep -qx "$(nombre "$(atras $hoy 7)")" && mal "se conservó un respaldo diario de hace 7 días que no es semanal ni mensual" || ok "el de hace 7 días ya no es diario (sale si no es el último de su semana/mes)"
printf '%s\n' "$cons" | grep -qx "$(nombre "$(atras $hoy 399)")" && mal "se conservó uno de hace 399 días" || ok "uno de hace 399 días se borra"
printf '%s\n' "$cons" | cut -c11-16 | sort -u | wc -l | { read -r m; [ "$m" -ge 6 ] && ok "hay respaldos de $m meses distintos (≥ 6)" || mal "solo $m meses"; }

echo "2) Pocos respaldos: no se borra nada"
c3=$(printf '%s\n%s\n%s\n' "$(nombre 20261108)" "$(nombre 20261109)" "$(nombre 20261110)" | rotar.sh | wc -l)
[ "$c3" = 0 ] && ok "3 respaldos → 0 borrados" || mal "borró $c3 de 3"

echo "3) Dos respaldos el mismo día: se conserva el más reciente de ese día (si ya sobran otros)"
sal=$( { for i in 0 1 2 3 4 5 6 7 8 9; do nombre "$(atras $hoy $i)"; done; echo nutrisaas-20261105-150000.dump.age; } | rotar.sh)
printf '%s\n' "$sal" | grep -qx nutrisaas-20261105-030000.dump.age && ok "el de las 03:00 del día 5 se descarta" || mal "no descartó el más antiguo del día"
printf '%s\n' "$sal" | grep -qx nutrisaas-20261105-150000.dump.age && mal "descartó el más reciente del día" || ok "el de las 15:00 del día 5 se conserva"

echo "4) Entradas ajenas (manifiestos, sumas, otros archivos) nunca se proponen para borrar"
ajenas=$(printf 'nutrisaas-20260101-030000.manifiesto.txt\nfoto.jpg\nnutrisaas-20260101-030000.dump.age.sha256\n' | rotar.sh | wc -l)
[ "$ajenas" = 0 ] && ok "ignoradas" || mal "propuso borrar archivos ajenos"

echo "5) Semanas ISO en el cambio de año"
a=$(printf '%s\n' "$(nombre 20261231)" "$(nombre 20270101)" | rotar.sh | wc -l)
[ "$a" = 0 ] && ok "31-dic y 1-ene se conservan" || mal "borró en el cambio de año"

[ "$fallos" = 0 ] && { echo "Rotación: todo correcto"; exit 0; } || { echo "Rotación: $fallos fallos"; exit 1; }

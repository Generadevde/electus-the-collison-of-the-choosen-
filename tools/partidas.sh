#!/usr/bin/env bash
# Partidas automáticas de bots, aceleradas. Uso: tools/partidas.sh "opções" sementes...
# Ex.: tools/partidas.sh "--br=8" 1 2 3
cd "$(dirname "$0")/.." || exit 1
op="$1"; shift; ruim=0
for s in "$@"; do
  r=$(timeout 280 tools/godot.sh --headless --fixed-fps 60 --path . -- --auto --so-bots $op --semente=$s 2>&1); c=$?
  echo "$r" | grep -E "^AUTO|SCRIPT ERROR|^ERROR" | grep -vE "at exit|leaked" | head -5 | sed "s/^/[$op semente $s] /"
  if [ $c -ne 0 ] || echo "$r" | grep -q "SCRIPT ERROR"; then ruim=1; fi
done
exit $ruim

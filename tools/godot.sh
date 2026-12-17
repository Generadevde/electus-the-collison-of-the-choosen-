#!/usr/bin/env bash
# Encontra o Godot 4 instalado na máquina sem instalar nada.
# Ordem: variável GODOT, comando "godot" no PATH, binários conhecidos na pasta pessoal.
set -e
if [ -n "$GODOT" ] && [ -x "$GODOT" ]; then exec "$GODOT" "$@"; fi
if command -v godot >/dev/null 2>&1; then exec godot "$@"; fi
# Escolhe a versão 4.x mais alta entre os binários encontrados.
CAND=$(ls -1 "$HOME"/Genera/Godot_v4*_linux.x86_64 "$HOME"/Godot_v4*_linux.x86_64 2>/dev/null \
  | awk -F/ '{print $NF"\t"$0}' | sort -V | tail -1 | cut -f2)
if [ -n "$CAND" ]; then exec "$CAND" "$@"; fi
echo "Godot 4 não encontrado. Defina GODOT=/caminho/do/godot" >&2
exit 127

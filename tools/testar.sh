#!/usr/bin/env bash
# Verifica o catálogo, importa, roda os testes e confirma que o jogo abre sem erros.
cd "$(dirname "$0")/.." || exit 1
set -o pipefail
python3 tools/verificar.py || exit 1
timeout 120 tools/godot.sh --headless --path . --import >${TMPDIR:-/tmp}/electus_import.log 2>&1
if grep -E "SCRIPT ERROR|Parse Error" ${TMPDIR:-/tmp}/electus_import.log; then exit 1; fi
timeout 1500 tools/godot.sh --headless --fixed-fps 60 --path . -s res://tests/rodar_testes.gd -- "$@" 2>&1 | tee ${TMPDIR:-/tmp}/electus_testes.log | grep -v "^Godot Engine" || { echo "TESTES FALHARAM"; exit 1; }
if grep -E "ERROR" "${TMPDIR:-/tmp}/electus_testes.log" | grep -vE "at exit|leaked"; then echo "HOUVE ERRO DURANTE OS TESTES"; exit 1; fi
saida=$(timeout 60 tools/godot.sh --headless --fixed-fps 60 --path . --quit-after 300 2>&1)
if echo "$saida" | grep -E "ERROR"; then echo "O JOGO ABRIU COM ERROS"; exit 1; fi
echo "Jogo abre sem erros."

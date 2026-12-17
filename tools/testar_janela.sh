#!/usr/bin/env bash
# Testes com janela, teclado e mouse simulados (tests/janela_*.gd). Não mexa no mouse enquanto roda.
# Uso: tools/testar_janela.sh [pasta_para_fotos] [--so=nome]
cd "$(dirname "$0")/.." || exit 1
f="$1"; [ $# -gt 0 ] && shift
timeout 170 tools/godot.sh --path . -s res://tests/rodar_testes.gd -- --janela ${f:+--fotos="$f"} "$@" 2>&1 | grep -vE "^(Godot|Vulkan)|^$"
exit ${PIPESTATUS[0]}

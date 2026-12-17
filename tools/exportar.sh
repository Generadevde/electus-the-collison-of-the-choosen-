#!/usr/bin/env bash
# Exporta para build/. O modelo de exportação precisa ter a mesma versão do Godot;
# se não houver, usa o 4.x mais próximo já instalado (avisa na tela), sem baixar nada.
cd "$(dirname "$0")/.." || exit 1
mkdir -p build
T="$HOME/.local/share/godot/export_templates"
V=$(tools/godot.sh --version | sed -E 's/^([0-9.]+)\.(stable).*/\1.\2/')
cp export_presets.cfg "${TMPDIR:-/tmp}/electus_presets.bak"
trap 'cp "${TMPDIR:-/tmp}/electus_presets.bak" export_presets.cfg' EXIT
if [ ! -f "$T/$V/linux_release.x86_64" ]; then
  M=$(echo "$V" | cut -d. -f1-2)
  P=$(ls -d "$T/$M"*/ 2>/dev/null | sort -V | tail -1)
  [ -f "${P}linux_release.x86_64" ] || { echo "Sem modelos de exportação para $V"; exit 1; }
  echo "Modelo $V ausente; usando $(basename "$P")"
  sed -i "s#custom_template/release=\"\"#custom_template/release=\"${P}linux_release.x86_64\"#; s#custom_template/debug=\"\"#custom_template/debug=\"${P}linux_debug.x86_64\"#" export_presets.cfg
fi
tools/godot.sh --headless --path . --export-release "Linux" build/electus.x86_64 2>&1 | grep -E "ERROR|WARNING" | head -20
ls -la build/

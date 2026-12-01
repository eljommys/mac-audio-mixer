#!/bin/bash
# Compila en Release, instala la app en /Applications y la abre.
set -euo pipefail
cd "$(dirname "$0")/.."
APP="Audio Mixer.app"
scripts/build.sh Release
pkill -x "Audio Mixer" 2>/dev/null && sleep 0.5 || true
pkill -x Mixer 2>/dev/null && sleep 0.5 || true   # nombre de las primeras versiones
rm -rf "/Applications/$APP" /Applications/Mixer.app
cp -R "build/Build/Products/Release/$APP" /Applications/
open "/Applications/$APP"
echo "Instalada en /Applications/$APP"

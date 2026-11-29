#!/bin/bash
# Compila en Release, instala la app en /Applications y la abre.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh Release
pkill -x Mixer 2>/dev/null && sleep 0.5 || true
rm -rf /Applications/Mixer.app
cp -R build/Build/Products/Release/Mixer.app /Applications/
open /Applications/Mixer.app
echo "Instalada en /Applications/Mixer.app"

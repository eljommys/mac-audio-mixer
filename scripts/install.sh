#!/bin/bash
# Compila en Release, instala la app en /Applications y la abre.
set -euo pipefail
cd "$(dirname "$0")/.."
APP="Audio Mixer.app"
scripts/build.sh Release
# Con «siempre abierto», macOS reabriría la app al cerrarla: primero se descarga el agente (la app lo
# vuelve a registrar sola al abrirse), y luego se cierra cualquier copia que quede.
launchctl bootout "gui/$(id -u)/com.rackslabs.mixer.agent" 2>/dev/null || true
pkill -x "Audio Mixer" 2>/dev/null && sleep 0.5 || true
pkill -x Mixer 2>/dev/null && sleep 0.5 || true   # nombre de las primeras versiones
rm -rf "/Applications/$APP" /Applications/Mixer.app
cp -R "build.noindex/Build/Products/Release/$APP" /Applications/
# La única instalación es la de /Applications: las compilaciones de la carpeta del proyecto se quitan
# del registro de apps del sistema (se registran solas en cuanto se abren, p. ej. en las pruebas).
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
for config in Debug Release; do
    "$LSREG" -u "$PWD/build.noindex/Build/Products/$config/$APP" 2>/dev/null || true
done
open "/Applications/$APP"
echo "Instalada en /Applications/$APP"

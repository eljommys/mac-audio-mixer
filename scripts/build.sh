#!/bin/bash
# Compila la app desde la terminal. Uso: scripts/build.sh [Debug|Release]
# Limpia las variables de MacPorts/Homebrew que rompen la compilación de módulos del sistema.
set -euo pipefail
cd "$(dirname "$0")/.."
unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH OBJC_INCLUDE_PATH LIBRARY_PATH CFLAGS CPPFLAGS LDFLAGS
CONFIG="${1:-Debug}"
xcodegen generate --quiet
xcodebuild -project Mixer.xcodeproj -scheme Mixer -configuration "$CONFIG" \
  -derivedDataPath build -destination 'platform=macOS' build | grep -E "^\/.*: (error|warning):|^\*\* |^error:" || true
# Las compilaciones de desarrollo no deben aparecer en Spotlight ni pasar por «la app» ante el sistema:
# la única instalación es la de /Applications.
touch build/.metadata_never_index
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
  -u "$PWD/build/Build/Products/$CONFIG/Audio Mixer.app" 2>/dev/null || true
echo "App: build/Build/Products/$CONFIG/Audio Mixer.app"

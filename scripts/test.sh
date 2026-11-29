#!/bin/bash
# Ejecuta los tests de la lógica de audio.
set -euo pipefail
cd "$(dirname "$0")/../Packages/AudioCore"
unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH OBJC_INCLUDE_PATH LIBRARY_PATH CFLAGS CPPFLAGS LDFLAGS
swift test "$@"

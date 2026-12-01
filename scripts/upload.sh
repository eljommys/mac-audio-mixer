#!/bin/bash
# Archiva, firma para la Mac App Store y sube la compilación a App Store Connect.
#
# La app tiene que existir ya en App Store Connect (eso se crea a mano una vez).
#
# Uso:
#   scripts/upload.sh                 # con la cuenta añadida en Xcode › Ajustes › Cuentas
#   ASC_KEY_ID=… ASC_ISSUER_ID=… scripts/upload.sh   # con una clave de la API de App Store Connect
#   scripts/upload.sh --export-only   # firma y deja el paquete en build.noindex/export, sin subirlo
#
# La clave .p8 va en ~/.appstoreconnect/private_keys/AuthKey_<id>.p8. El Issuer ID está en
# App Store Connect › Usuarios y acceso › Integraciones › Claves, encima de la tabla.

set -euo pipefail
cd "$(dirname "$0")/.."
unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH OBJC_INCLUDE_PATH LIBRARY_PATH CFLAGS CPPFLAGS LDFLAGS

TEAM_ID="25G3Q8388L"
ARCHIVE="build.noindex/Mixer.xcarchive"
EXPORT_DIR="build.noindex/export"
DESTINATION="upload"
[[ "${1:-}" == "--export-only" ]] && DESTINATION="export"

AUTH=()
if [[ -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
    KEY="$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8"
    [[ -f "$KEY" ]] || { echo "error: no encuentro la clave en $KEY" >&2; exit 1; }
    AUTH=(-authenticationKeyPath "$KEY" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
    echo "==> Autenticación: clave de la API $ASC_KEY_ID"
else
    echo "==> Autenticación: cuenta de Xcode"
fi

echo "==> Comprobaciones"
scripts/test.sh >/dev/null
python3 AppStore/comprobar-limites.py >/dev/null

echo "==> Archivando"
xcodegen generate --quiet
rm -rf "$ARCHIVE"
xcodebuild -project Mixer.xcodeproj -scheme Mixer -configuration Release \
    -destination 'generic/platform=macOS' \
    -archivePath "$ARCHIVE" -derivedDataPath build.noindex \
    -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} \
    archive | grep -E "^\*\* |error:" || true
[[ -d "$ARCHIVE" ]] || { echo "error: no se generó el archivo" >&2; exit 1; }

echo "==> Firmando para la Mac App Store y $( [[ $DESTINATION == upload ]] && echo subiendo || echo exportando )"
rm -rf "$EXPORT_DIR"
OPTIONS="$(mktemp -t export-options).plist"
cat > "$OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>$DESTINATION</string>
	<key>teamID</key>
	<string>$TEAM_ID</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>uploadSymbols</key>
	<true/>
</dict>
</plist>
PLIST
xcodebuild -exportArchive \
    -archivePath "$ARCHIVE" \
    -exportPath "$EXPORT_DIR" \
    -exportOptionsPlist "$OPTIONS" \
    -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} 2>&1 | grep -vE "^\s*$" | tail -25

echo "==> Listo. La compilación tarda unos minutos en aparecer en App Store Connect."

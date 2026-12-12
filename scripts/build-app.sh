#!/bin/zsh
# Baut build/GitMenu.app (Release).
# Signiert wird mit der Developer ID aus dem Schlüsselbund, sonst ad-hoc. Eine andere Identität
# lässt sich mit GITMENU_SIGN_IDENTITY setzen ("-" erzwingt ad-hoc).
# Mit --install wird die App zusätzlich nach /Applications kopiert.
set -euo pipefail
cd "${0:A:h}/.."

swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="build/GitMenu.app"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/GitMenu" "$app/Contents/MacOS/GitMenu"
cp Support/Info.plist "$app/Contents/Info.plist"
# Icon neu zeichnen mit: swift scripts/make-icon.swift Support/AppIcon.icns
cp Support/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Die GPL verlangt, dass der Lizenztext mit der App weitergegeben wird.
cp LICENSE "$app/Contents/Resources/LICENSE"

identity="${GITMENU_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)}"
if [[ -n "$identity" && "$identity" != "-" ]]; then
  # Hardened Runtime und Zeitstempel braucht die Notarisierung.
  codesign --force --options runtime --timestamp --sign "$identity" "$app"
  echo "Signiert mit: $identity"
else
  codesign --force --sign - "$app"
  echo "Ad-hoc signiert (keine Developer ID gefunden) – der Updater installiert solche Builds nicht."
fi
echo "Gebaut: $app"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x GitMenu || true
  rm -rf /Applications/GitMenu.app
  cp -R "$app" /Applications/
  echo "Installiert: /Applications/GitMenu.app"
fi

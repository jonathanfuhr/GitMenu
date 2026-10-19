#!/bin/zsh
# Baut build/GitMenu.app (Release, ad-hoc signiert).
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
codesign --force --sign - "$app"
echo "Gebaut: $app"

if [[ "${1:-}" == "--install" ]]; then
  pkill -x GitMenu || true
  rm -rf /Applications/GitMenu.app
  cp -R "$app" /Applications/
  echo "Installiert: /Applications/GitMenu.app"
fi

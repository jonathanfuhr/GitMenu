#!/bin/zsh
# Baut, signiert und veröffentlicht ein GitHub-Release mit GitMenu-<Version>.zip.
# Die Version kommt aus Support/Info.plist, die Release-Notizen aus der Datei im ersten Argument.
#
#   ./scripts/release.sh notizen.md
#
# Notarisiert wird mit dem ersten vorhandenen notarytool-Profil aus GITMENU_NOTARY_PROFILE,
# "GitMenu" oder "thd-notary" (gleiches Team ZE4XWHHK24, das teilen sich die Projekte).
set -euo pipefail
cd "${0:A:h}/.."

notes="${1:?Release-Notizen als Datei angeben}"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Support/Info.plist)"
tag="v$version"
zip="build/GitMenu-$version.zip"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Es gibt nicht committete Änderungen – erst committen." >&2
  exit 1
fi
if gh release view "$tag" >/dev/null 2>&1; then
  echo "Release $tag gibt es schon." >&2
  exit 1
fi

./scripts/build-app.sh
codesign --verify --strict --verbose=1 build/GitMenu.app

rm -f "$zip"
ditto -c -k --keepParent build/GitMenu.app "$zip"

profile=""
for candidate in ${GITMENU_NOTARY_PROFILE:-} GitMenu thd-notary; do
  if xcrun notarytool history --keychain-profile "$candidate" >/dev/null 2>&1; then
    profile="$candidate"
    break
  fi
done

if [[ -n "$profile" ]]; then
  echo "Notarisiere mit Profil „$profile“ …"
  result="$(xcrun notarytool submit "$zip" --keychain-profile "$profile" --wait 2>&1)"
  echo "$result" | tail -3
  if ! echo "$result" | grep -q "status: Accepted"; then
    echo "Notarisierung abgelehnt – Details: xcrun notarytool log <id> --keychain-profile $profile" >&2
    exit 1
  fi
  xcrun stapler staple build/GitMenu.app
  rm -f "$zip"
  ditto -c -k --keepParent build/GitMenu.app "$zip"
  echo "Notarisiert."
else
  echo "Kein notarytool-Profil gefunden – Release ist signiert, aber nicht notarisiert."
fi

git push origin HEAD
gh release create "$tag" "$zip" --title "GitMenu $version" --notes-file "$notes" --target "$(git rev-parse HEAD)"
echo "Veröffentlicht: $tag"

#!/usr/bin/env bash
# Packs the release Pruno.app into build/installer/Pruno-<version>.dmg, with
# a link to /Applications to drag it onto.
# Usage: installer/macos/make-dmg.sh <version>
set -euo pipefail
version="${1:?version}"
app="build/macos/Build/Products/Release/Pruno.app"
out="build/installer/Pruno-${version}.dmg"
[ -d "$app" ] || { echo "Build the app first: $app is missing" >&2; exit 1; }

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"

mkdir -p build/installer
rm -f "$out"
hdiutil create -volname "Pruno ${version}" -srcfolder "$stage" \
  -fs HFS+ -format UDZO -ov "$out" >/dev/null
echo "$out"

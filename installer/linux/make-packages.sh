#!/usr/bin/env bash
# Packs the release Linux bundle into build/installer/:
#   pruno_<version>_amd64.deb   for Ubuntu, Debian and their relatives
#   Pruno-<version>-x86_64.AppImage   runs on most other distributions
# Usage: installer/linux/make-packages.sh <version>
set -euo pipefail
version="${1:?version}"
bundle="build/linux/x64/release/bundle"
here="$(cd "$(dirname "$0")" && pwd)"
out="build/installer"
[ -x "$bundle/pruno" ] || { echo "Build the app first: $bundle is missing" >&2; exit 1; }
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

icon() { # icon <size> <dest>
  if command -v convert >/dev/null; then
    convert assets/icon/pruno.png -resize "$1x$1" "$2"
  else
    cp assets/icon/pruno.png "$2"
  fi
}

# --- .deb ---------------------------------------------------------------
deb="$work/deb"
mkdir -p "$deb/DEBIAN" "$deb/opt/pruno" "$deb/usr/bin" \
  "$deb/usr/share/applications" "$deb/usr/share/icons/hicolor/256x256/apps"
cp -R "$bundle/." "$deb/opt/pruno/"
ln -s /opt/pruno/pruno "$deb/usr/bin/pruno"
cp "$here/pruno.desktop" "$deb/usr/share/applications/pruno.desktop"
icon 256 "$deb/usr/share/icons/hicolor/256x256/apps/pruno.png"
size_kb="$(du -sk "$deb" | cut -f1)"
cat > "$deb/DEBIAN/control" <<CONTROL
Package: pruno
Version: ${version}
Section: utils
Priority: optional
Architecture: amd64
Depends: libgtk-3-0, libnotify4
Recommends: policykit-1 | pkexec
Suggests: smartmontools
Installed-Size: ${size_kb}
Maintainer: BleuPhoenix <jemshi101@gmail.com>
Homepage: https://github.com/Jemshi101/Pruno
Description: Free up disk space without breaking your dev setup
 Pruno cleans system junk, developer caches and unused package versions,
 moves caches to another drive the proper way, and makes links between
 folders. Every delete is previewed first.
CONTROL
dpkg-deb -Zxz --root-owner-group --build "$deb" "$out/pruno_${version}_amd64.deb" >/dev/null
echo "$out/pruno_${version}_amd64.deb"

# --- AppImage -------------------------------------------------------------
appdir="$work/Pruno.AppDir"
mkdir -p "$appdir/usr/lib/pruno"
cp -R "$bundle/." "$appdir/usr/lib/pruno/"
cp "$here/pruno.desktop" "$appdir/pruno.desktop"
icon 256 "$appdir/pruno.png"
cat > "$appdir/AppRun" <<'APPRUN'
#!/bin/sh
here="$(dirname "$(readlink -f "$0")")"
exec "$here/usr/lib/pruno/pruno" "$@"
APPRUN
chmod +x "$appdir/AppRun"
tool="$work/appimagetool"
curl -fsSL -o "$tool" \
  https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage
chmod +x "$tool"
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=x86_64 "$tool" --no-appstream "$appdir" \
  "$out/Pruno-${version}-x86_64.AppImage" >/dev/null
echo "$out/Pruno-${version}-x86_64.AppImage"

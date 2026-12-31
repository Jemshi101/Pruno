#!/usr/bin/env bash
# Prints the CHANGELOG.md section for <version>. Fails when the tag does not
# match the version, or the section is missing or empty.
# Usage: tool/release-notes.sh <version> [<tag>]
set -euo pipefail
version="${1:?version}"
tag="${2:-v$version}"
[ "$tag" = "v$version" ] || { echo "Tag $tag does not match pubspec version $version" >&2; exit 1; }
notes="$(awk -v v="$version" '
  /^## \[/ || /^\[[^]]+\]: / {
    if (inside) exit
    inside = index($0, "## [" v "]") == 1
    next
  }
  inside { print }
' CHANGELOG.md | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' | sed '/./,$!d')"
[ -n "$notes" ] || { echo "CHANGELOG.md has no notes for $version" >&2; exit 1; }
printf '%s\n' "$notes"

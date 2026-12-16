#!/bin/sh
# Sets the app version everywhere it lives: CMakeLists.txt and a new <release> in the metainfo.
#   scripts/bump_version.sh 0.2.0
set -eu
v=${1#v}
case "$v" in
  [0-9]*.[0-9]*.[0-9]*) ;;
  *) echo "usage: $0 MAJOR.MINOR.PATCH" >&2; exit 2 ;;
esac
root=$(cd "$(dirname "$0")/.." && pwd)
meta=$(ls "$root"/packaging/flatpak/*.metainfo.xml)
date=$(date -u +%Y-%m-%d)

tmp=$(mktemp)
sed "s/^project(holotext VERSION [0-9][0-9.]*/project(holotext VERSION $v/" "$root/CMakeLists.txt" > "$tmp"
cat "$tmp" > "$root/CMakeLists.txt"
awk -v v="$v" -v d="$date" '
  { print }
  /<releases>/ && !done { printf "    <release version=\"%s\" date=\"%s\"/>\n", v, d; done = 1 }
' "$meta" > "$tmp"
cat "$tmp" > "$meta"
rm -f "$tmp"

"$root/scripts/check_version.sh" "$v"

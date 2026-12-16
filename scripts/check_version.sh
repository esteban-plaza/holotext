#!/bin/sh
# Fails unless CMakeLists.txt and the metainfo's latest release agree (and match $1, e.g. a tag "v0.2.0", if given).
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cmake=$(sed -n 's/^project(holotext VERSION \([0-9][0-9.]*\).*/\1/p' "$root/CMakeLists.txt")
meta=$(sed -n 's/.*<release version="\([^"]*\)".*/\1/p' "$root"/packaging/flatpak/*.metainfo.xml | head -n1)
expected=${1:-$cmake}
expected=${expected#v}
status=0
for pair in "CMakeLists.txt:$cmake" "metainfo:$meta"; do
  name=${pair%%:*}; value=${pair#*:}
  if [ "$value" = "$expected" ]; then echo "ok   $name: $value"; else echo "FAIL $name: $value (expected $expected)"; status=1; fi
done
exit $status

#!/bin/sh
# Turns a built Holotext.app into a self-contained, signed .dmg.
#
#   scripts/macos_package.sh BUILD_DIR OUT.dmg
#
# Signing: with MACOS_SIGN_IDENTITY set ("Developer ID Application: …") the app is signed with it
# (hardened runtime); otherwise it gets an ad-hoc signature, which Apple Silicon requires to run at all.
set -eu
build=$1
out=$2
root=$(cd "$(dirname "$0")/.." && pwd)
app="$build/Holotext.app"

macdeployqt "$app" -qmldir="$root/qml" -always-overwrite

identity=${MACOS_SIGN_IDENTITY:--}
if [ "$identity" = "-" ]; then
  codesign --force --deep --sign - "$app"
else
  # Inner bundles first (QtWebEngineProcess.app), then the frameworks, then the app.
  find "$app/Contents" -name "*.app" -prune -mindepth 1 -print0 |
    xargs -0 -I{} codesign --force --options runtime --timestamp --sign "$identity" \
      --entitlements "$root/packaging/macos/webengine.entitlements" "{}"
  codesign --force --deep --options runtime --timestamp --sign "$identity" \
    --entitlements "$root/packaging/macos/webengine.entitlements" "$app"
fi
codesign --verify --deep --strict "$app"

stage=$(mktemp -d)
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"
rm -f "$out"
hdiutil create -volname Holotext -srcfolder "$stage" -fs HFS+ -format UDZO "$out" >/dev/null
rm -rf "$stage"
echo "wrote $out"

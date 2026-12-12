#!/bin/sh
# Builds ToDo for Apple Silicon and Intel and packs it into dist/ToDo.dmg
# (open it, drag ToDo into Applications).
#
# Usage: tools/make-release.sh
# Email sign-in and sync are included only if ToDo/Supabase.plist exists (see docs/supabase-setup.md).
set -e
cd "$(dirname "$0")/.."

build=build.noindex/release
out=dist
rm -rf "$build" "$out"
mkdir -p "$out"

[ -f ToDo/Supabase.plist ] && echo "• Supabase.plist found: sign-in and sync included" \
                           || echo "• No Supabase.plist: this build works offline only"

xcodebuild -project ToDo.xcodeproj -scheme ToDo -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$build" \
  ONLY_ACTIVE_ARCH=NO build | grep -E "error:|BUILD" || true

app="$build/Build/Products/Release/ToDo.app"
[ -d "$app" ] || { echo "Build failed"; exit 1; }
echo "• Architectures: $(lipo -archs "$app/Contents/MacOS/ToDo")"

# Ad-hoc signature (no Apple Developer ID): macOS asks once before the first launch.
codesign --force --deep -s - "$app"

stage="$build/dmg"
mkdir -p "$stage"
ditto "$app" "$stage/ToDo.app"
ln -s /Applications "$stage/Applications"
hdiutil create -volname "ToDo" -srcfolder "$stage" -fs HFS+ -format UDZO -ov "$out/ToDo.dmg" >/dev/null

shasum -a 256 "$out/ToDo.dmg" | tee "$out/ToDo.dmg.sha256"
echo "• Ready: $out/ToDo.dmg ($(du -h "$out/ToDo.dmg" | cut -f1))"

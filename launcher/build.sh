#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
output=${1:-"$src/build"}
mkdir -p "$output"
output=$(cd -- "$output" && pwd -P)
app="$output/3r1 MetalBridge.app"
stage=$(mktemp -d "$output/.metalbridge.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT

bundle="$stage/3r1 MetalBridge.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
module_cache=${CLANG_MODULE_CACHE_PATH:-"$stage/module-cache"}
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -target arm64-apple-macos27.0 -parse-as-library -O -framework AppKit -framework SwiftUI \
    "$src/MetalBridge.swift" "$src/LauncherView.swift" "$src/Localization.swift" \
    -o "$bundle/Contents/MacOS/MetalBridge"
cp "$src/metalbridge.sh" "$src/profiles.sh" "$bundle/Contents/Resources/"
for language in "$src"/Resources/*.lproj; do
    plutil -lint "$language/Localizable.strings" >/dev/null
    cp -R "$language" "$bundle/Contents/Resources/"
done
cp "$src/Info.plist" "$bundle/Contents/Info.plist"
CLANG_MODULE_CACHE_PATH="$module_cache" swift "$src/MakeIcon.swift" "$bundle/Contents/Resources/MetalBridge.icns"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
if [[ -e "$app" ]]; then
    mv -- "$app" "$stage/previous.app"
fi
if ! mv -- "$bundle" "$app"; then
    [[ ! -e "$stage/previous.app" ]] || mv -- "$stage/previous.app" "$app"
    exit 1
fi
printf '%s\n' "$app"

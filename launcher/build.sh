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
CLANG_MODULE_CACHE_PATH="$stage/module-cache" swiftc -O -framework AppKit \
    "$src/MetalBridge.swift" -o "$bundle/Contents/MacOS/MetalBridge"
cp "$src/metalbridge.sh" "$bundle/Contents/Resources/metalbridge.sh"
cp "$src/Info.plist" "$bundle/Contents/Info.plist"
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

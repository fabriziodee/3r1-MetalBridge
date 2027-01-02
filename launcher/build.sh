#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
output=${1:-"$src/build"}
engine_archive=${2:-}
mkdir -p "$output"
output=$(cd -- "$output" && pwd -P)
app="$output/3r1 MetalBridge.app"
stage=$(mktemp -d "$output/.metalbridge.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT

bundle="$stage/3r1 MetalBridge.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
module_cache=${CLANG_MODULE_CACHE_PATH:-"$stage/module-cache"}
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -target arm64-apple-macos27.0 -parse-as-library -O -framework AppKit -framework SwiftUI \
    "$src/MetalBridge.swift" "$src/LauncherView.swift" "$src/Localization.swift" "$src/BundledEngine.swift" \
    "$src/ShaderPreparation.swift" "$src/ViceMacTelemetry.swift" "$src/EngineSwitches.swift" "$src/EngineSwitchEditor.swift" \
    "$src/LaunchPreset.swift" "$src/PresetLibrary.swift" \
    -o "$bundle/Contents/MacOS/MetalBridge"
cp "$src/metalbridge.sh" "$src/profiles.sh" "$src/vice-profiles.sh" "$src/engine-overrides.sh" \
    "$src/driver-messages.sh" "$src/m1-max-quality.txt" \
    "$src/rush-arm64.sh" "$src/rush-report.py" "$src/rush-watchdog.py" "$bundle/Contents/Resources/"
cp "$src/../NOTICE" "$bundle/Contents/Resources/"
if [[ -n "$engine_archive" ]]; then
    package="$src/engine-package.plist"
    expected=$(/usr/bin/plutil -extract sha256 raw -o - "$package")
    installer=$(/usr/bin/plutil -extract installerSHA256 raw -o - "$package")
    filename=$(/usr/bin/plutil -extract archive raw -o - "$package")
    [[ $(shasum -a 256 "$engine_archive" | cut -d ' ' -f 1) == "$expected" ]] ||
        { printf '%s\n' 'Engine archive differs from the verified upstream package.' >&2; exit 1; }
    [[ $(shasum -a 256 "$src/vendor/victory/install-engine.sh" | cut -d ' ' -f 1) == "$installer" ]] ||
        { printf '%s\n' 'Engine installer differs from the corresponding upstream source.' >&2; exit 1; }
    resources="$bundle/Contents/Resources"
    cp "$package" "$src/engine-setup.sh" "$resources/"
    cp -R "$src/vendor/victory" "$resources/victory"
    cp "$engine_archive" "$resources/$filename"
    printf '%s  %s\n' "$expected" "$filename" > "$resources/$filename.sha256"
fi
for language in "$src"/Resources/*.lproj; do
    plutil -lint "$language/Localizable.strings" >/dev/null
    cp -R "$language" "$bundle/Contents/Resources/"
done
cp "$src/Resources/BridgeAtNight.png" "$bundle/Contents/Resources/"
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

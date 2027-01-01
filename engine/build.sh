#!/bin/bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
    printf 'Usage: %s <prepared ViceMac checkout> [Windows C compiler]\n' "$0" >&2
    exit 2
fi

here=$(cd -- "$(dirname -- "$0")" && pwd -P)
engine=$(cd -- "$1" && pwd -P)
compiler=${2:-$(command -v x86_64-w64-mingw32-gcc || true)}
if [[ ! -x "$engine/tools/macos/repro-native.sh" || -z "$compiler" ]]; then
    printf 'A prepared ViceMac checkout and a Windows C compiler are required.\n' >&2
    exit 2
fi

patch="$here/metalbridge-native.patch"
cd "$engine"
if ! git apply --reverse --check "$patch" 2>/dev/null; then
    git apply --check "$patch"
    git apply "$patch"
fi

cargo_env=()
if [[ -d "$engine/target/cargo-cache/registry" ]]; then
    cargo_env=("CARGO_HOME=$engine/target/cargo-cache")
fi
env WINMAC_PREBUILT=0 "${cargo_env[@]+"${cargo_env[@]}"}" sh tools/macos/winmac.sh --version

mkdir -p target
stage=$(mktemp -d "$engine/target/.metalbridge-native.XXXXXXXX")
trap 'rmdir "$stage" 2>/dev/null || true' EXIT
sh tools/macos/metal-bridge.sh "$stage/bridge" "$compiler"
codesign --verify --strict "$stage/bridge/x86_64-unix/winmac_metal.so"
codesign --verify --strict "$stage/bridge/arm64-unix/winmac_metal.dylib"

installed="$engine/target/metalbridge-native"
previous=''
if [[ -e "$installed" ]]; then
    previous=$(mktemp -d "$engine/target/metalbridge-native-previous.XXXXXXXX")
    mv -- "$installed" "$previous/bridge"
fi
if ! mv -- "$stage/bridge" "$installed"; then
    [[ -z "$previous" ]] || mv -- "$previous/bridge" "$installed"
    exit 1
fi
printf '%s\n' "$installed"

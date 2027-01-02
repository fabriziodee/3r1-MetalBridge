#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
root=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-profiles.XXXXXXXX")
trap 'rm -rf -- "$root"' EXIT
config="$root/tools/macos"
mkdir -p "$config/zverdvd"
printf '%s\n' VICTORY_OUTPUT=1920x1080 VICTORY_UI_SIZE=1920x1080 > "$config/profile-zverdvd.txt"
printf '%s\n' VICTORY_OUTPUT=1664x936 VICTORY_UI_SIZE=1664x936 VICTORY_FFX_SCALE=1024x576 > "$config/profile-zverdvd_eco.txt"
printf '%s\n' VICTORY_FFX_SCALE=896x504 > "$config/zverdvd/speed.txt"
printf '%s\n' VICTORY_OUTPUT=1664x936 VICTORY_UI_SIZE=1664x936 VICTORY_FFX_SCALE=1152x648 \
    VICTORY_FRAMEGEN=mvfg VICTORY_CROWD_DENSITY=0.5 > "$config/zverdvd/play-now.txt"

fail() { printf '%s\n' "$*" >&2; exit 1; }
source "$src/profiles.sh"
framegen=auto
dualsense=auto
mouse=0
hdr=off
variant=standard
custom_output=2560x1440
custom_render=0.75
has() { printf '%s\n' "${graphics[@]}" | grep -Fx "$1" >/dev/null; }
check() {
    preset=$1
    resolve_profile "$root" "$2"
    actual=$(show_profile)
    expected=$(printf '%s\t%s\t%s' "$3" "$4" "$5")
    [[ "$actual" == "$expected" ]] || fail "$preset: $actual ($expected)"
}
mouse=direct
check speed 34359738368 1664x936 896x504 zverdvd_eco
has VICTORY_COPY_BACK_SPANS=0 || fail 'Missing VICTORY_COPY_BACK_SPANS'
has VICTORY_HEAP_SYNC_PAR_MIN=2048 || fail 'Missing VICTORY_HEAP_SYNC_PAR_MIN'
has VICTORY_HEAP_SYNC_SCRATCH=1 || fail 'Missing VICTORY_HEAP_SYNC_SCRATCH'
has VICTORY_HEAP_SYNC_SMALL=1 || fail 'Missing VICTORY_HEAP_SYNC_SMALL'
has VICTORY_METAL_ARGS_REUSE=1 || fail 'Missing VICTORY_METAL_ARGS_REUSE'
has VICTORY_METAL_ASYNC_RESIDENCY=1 || fail 'Missing VICTORY_METAL_ASYNC_RESIDENCY'
has VICTORY_METAL_COMPLETION_EARLY=1 || fail 'Missing VICTORY_METAL_COMPLETION_EARLY'
has VICTORY_METAL_HOLD_HEAP=1 || fail 'Missing VICTORY_METAL_HOLD_HEAP'
has VICTORY_METAL_HOLD_RELEASE=1 || fail 'Missing VICTORY_METAL_HOLD_RELEASE'
has VICTORY_METAL_MERGE_PASSES=1 || fail 'Missing VICTORY_METAL_MERGE_PASSES'
has VICTORY_METAL_MESH_PULL_SORT=1 || fail 'Missing VICTORY_METAL_MESH_PULL_SORT'
has VICTORY_METAL_PRESENT_ONE_PASS=1 || fail 'Missing VICTORY_METAL_PRESENT_ONE_PASS'
has VICTORY_METAL_PULL_MERGE=1 || fail 'Missing VICTORY_METAL_PULL_MERGE'
has VICTORY_METAL_RELEASE_BATCH=1 || fail 'Missing VICTORY_METAL_RELEASE_BATCH'
has VICTORY_METAL_RESIDENCY_BATCH=1 || fail 'Missing VICTORY_METAL_RESIDENCY_BATCH'
has VICTORY_METAL_SHARED_PSO=0 || fail 'Missing VICTORY_METAL_SHARED_PSO'
has VICTORY_METAL_SUBMIT_AHEAD=1 || fail 'Missing VICTORY_METAL_SUBMIT_AHEAD'
check balanced 34359738368 1664x936 1024x576 zverdvd_eco
! has VICTORY_METAL_SHARED_PSO=0 || fail 'Speed defaults leaked.'
mouse=0
check speed 34359738368 1664x936 896x504 zverdvd_eco
! has VICTORY_METAL_SHARED_PSO=0 || fail 'Mouse defaults leaked.'
check speed 34359738368 1664x936 896x504 zverdvd_eco
! has VICTORY_FRAMEGEN=mvfg || fail 'Speed must default to no frame generation.'
check balanced 34359738368 1664x936 1024x576 zverdvd_eco
check quality 34359738368 1920x1080 1280x720 zverdvd
check recommended 34359738368 1664x936 1152x648 zverdvd
has VICTORY_FRAMEGEN=mvfg
has VICTORY_DUALSENSE=1
has VICTORY_CROWD_DENSITY=0.5
check recommended 25769803776 1664x936 1024x576 zverdvd_eco
has VICTORY_FRAMEGEN=mvfg
framegen=off
mouse=direct
check recommended 34359738368 1664x936 1152x648 zverdvd
! has VICTORY_FRAMEGEN=mvfg || fail 'Frame generation was explicitly disabled.'
! has VICTORY_DUALSENSE=1 || fail 'Mouse must not enable DualSense automatically.'
variant=diagnostics
hdr=on
check custom 34359738368 2560x1440 1920x1080 zverdvd
has VICTORY_FFX_SCALE=0.75
has VICTORY_METAL_CPU_TIMES=1
has VICTORY_METAL_GPU_TIMES=1
has VICTORY_METAL_QUEUE_STATS=1
has VICTORY_HDR=1
variant=stable
check speed 34359738368 1664x936 896x504 zverdvd_eco
! has VICTORY_METAL_CPU_TIMES=1 || fail 'Diagnostics leaked when changing profile.'
printf '%s\n' 'Preset matrix passed.'

if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]]; then
    printf '%s\n' 'ViceMac driver test requires Apple Silicon macOS.'
    exit 0
fi
macos_version=$(sw_vers -productVersion)
if [[ ${macos_version%%.*} -lt 27 ]]; then
    printf '%s\n' 'ViceMac driver test requires macOS 27 or later.'
    exit 0
fi

vice="$root/ViceMac checkout"
game="$root/Test Game.exe"
driver="$src/metalbridge.sh"
mkdir -p "$vice/tools/macos" "$vice/target/wine-cx/bin" "$vice/target/engine" \
    "$vice/target/metal/x86_64-windows" "$vice/target/metal/x86_64-unix"
printf '%s\n' fixture > "$game"
printf '%s\n' '{}' > "$vice/target/engine/engine.json"
for item in x86_64-windows/winmac_metal.dll x86_64-unix/winmac_metal.so; do
    printf '%s\n' fixture > "$vice/target/metal/$item"
done
for item in wine wineserver; do
    printf '%s\n' '#!/bin/sh' 'exit 1' > "$vice/target/wine-cx/bin/$item"
    chmod +x "$vice/target/wine-cx/bin/$item"
done
cat > "$vice/tools/macos/repro-native.sh" <<'STUB'
#!/bin/bash
set -eu
[[ "$RAYS" == 0 && "$WINMAC_PACE_32" == 1 && -z "${FORJAVI_WINE+x}" && -f "$1" ]]
env | grep '^WINMAC_' > "$HOME/vice-launch-options"
printf 'BRIDGE_DIR=%s\n' "${BRIDGE_DIR-unset}" >> "$HOME/vice-launch-options"
printf '%s\n' 'ViceMac launch reached the stub.'
STUB
chmod +x "$vice/tools/macos/repro-native.sh"
vice_command() {
    local action=$1
    shift
    HOME="$root" WINMAC_HDR=1 bash "$driver" "$action" "$vice" "$game" controller --preset m1-max-quality "$@"
}
expected=$(printf '1280x720\t640x368\tm1-max-quality\tmetalfx\t3')
[[ "$(vice_command describe)" == "$expected" && "$(vice_command check)" == "$expected" ]]
[[ "$(vice_command describe --preset m1-max-performance)" == "$(printf '1280x720\t576x336\tm1-max-performance\tmetalfx\t3')" ]]
[[ "$(vice_command describe --preset m1-max-native)" == "$(printf '1280x720\t576x336\tm1-max-native\tmetalfx\toff')" ]]
[[ "$(vice_command describe --preset m1-max-detail)" == "$(printf '1664x936\t736x416\tm1-max-detail\tmetalfx\t3')" ]]
[[ "$(vice_command describe --preset vicemac-standard)" == "$(printf '1920x1080\t960x544\tvicemac-standard\tmetalfx\t2')" ]]
source "$src/vice-profiles.sh"
[[ "$(silicon_preset 'Apple M1 Max' 34359738368)" == silicon-max ]]
[[ "$(silicon_preset 'Apple M4 Pro' 17179869184)" == silicon-base ]]
[[ "$(silicon_preset 'Apple M4 Pro' 25769803776)" == silicon-pro ]]
[[ "$(silicon_preset 'Apple M3 Ultra' 68719476736)" == silicon-ultra ]]
[[ "$(silicon_preset 'Unknown' '')" == silicon-base ]]
[[ "$(vice_command describe --preset silicon-max)" == "$(printf '1920x1080\t1120x624\tsilicon-max\tmetalfx\toff')" ]]
[[ ! -e "$root/vice-launch-options" ]]
has_vice() { grep -Fx "$1" "$root/vice-launch-options" >/dev/null; }
vice_command play
for assignment in WINMAC_OUTPUT=1280x720 WINMAC_UPSCALER_MODE=50% WINMAC_HDR=0 WINMAC_FSR4=0 \
    WINMAC_FIDELITYFX_METALFX=temporal WINMAC_METALFX_FG=1 WINMAC_METALFX_FG_FACTOR=3 \
    WINMAC_METAL_DRAWABLE=1272x686 WINMAC_METAL_ANISOTROPY=8 WINMAC_METAL_TEX_MIP_DROP=1; do
    has_vice "$assignment"
done
grep -qF 'ViceMac launch reached the stub.' "$root/Library/Logs/3r1 MetalBridge/"vicemac-*.log
fsr="$vice/target/metal-fsr4"
assets="$root/FSR runtime"
mkdir -p "$fsr/x86_64-windows" "$fsr/x86_64-unix" "$assets/src/fsr41x"
printf '%s\n' "$assets" > "$fsr/fsr4-root"
printf '%s\n' fixture > "$assets/src/fsr41x/fsr41x_reduced_grid.h"
printf '%s\n' fixture > "$fsr/x86_64-windows/winmac_metal.dll"
printf '%s\n' fixture > "$fsr/x86_64-unix/winmac_metal.so"
[[ "$(vice_command check --preset vicemac-standard)" == "$(printf '1920x1080\t960x544\tvicemac-standard\tfsr4-lite-rg\t2')" ]]
[[ "$(vice_command check --vice-upscaler fsr4)" == "$expected" ]]
[[ "$(vice_command check --vice-output 3840x2160)" == "$(printf '3840x2160\t1920x1080\tm1-max-quality\tmetalfx\t3')" ]]
[[ "$(vice_command check --preset m1-max-native --vice-output 3200x1800)" == "$(printf '3200x1800\t1440x816\tm1-max-native\tmetalfx\toff')" ]]
vice_command play --preset m1-max-native --vice-output 3200x1800
for assignment in WINMAC_OUTPUT=3200x1800 WINMAC_CONSOLE=series-s WINMAC_PRESENT_MAX=3200x1800 \
    WINMAC_UPSCALER=metalfx WINMAC_METAL_DRAWABLE=3200x1800 WINMAC_METALFX_FG=0 WINMAC_HDR=0; do
    has_vice "$assignment"
done
vice_command play --preset vicemac-standard --vice-crowd 0.40 --vice-traffic 0.60 --vice-draw 0.50 \
    --vice-keymap playstation --vice-aniso 4 --hdr on --prewarm 1 --variant diagnostics
for assignment in WINMAC_FSR4=1 WINMAC_FSR4_MODE=lite-rg WINMAC_METALFX_FG_FACTOR=2 \
    WINMAC_CROWD_DENSITY=0.40 WINMAC_TRAFFIC_DENSITY=0.60 WINMAC_DRAW_SCALE=0.50 WINMAC_KEYMAP=playstation \
    WINMAC_METAL_ANISOTROPY=4 WINMAC_HDR=1 WINMAC_PREWARM=1 WINMAC_METAL_STATS=1; do
    has_vice "$assignment"
done
vice_command play --vice-output 3840x2160 --vice-fg off --vice-mips 0 --vice-counter 0
for assignment in WINMAC_OUTPUT=3840x2160 WINMAC_CONSOLE=series-x WINMAC_METAL_DRAWABLE=3840x2160 \
    WINMAC_PRESENT_MAX=3840x2160 WINMAC_METALFX_FG=0 WINMAC_FRAME_RATE=60 WINMAC_METAL_TEX_MIP_DROP=0 \
    WINMAC_METAL_FPS_OVERLAY=0 WINMAC_FSR4=0; do
    has_vice "$assignment"
done
vice_command play --preset m1-max-native
for assignment in WINMAC_METALFX_FG=0 WINMAC_FRAME_RATE=60 WINMAC_AMBIENT=estimate \
    WINMAC_AMBIENT_SHADE=0 WINMAC_AMBIENT_FLOOR=0.65 WINMAC_AMBIENT_REFLECT_FLOOR=0.20 \
    WINMAC_METALFX_TEMPORAL_CLAMP=1 WINMAC_ONE_TIME_DRAWS=1 WINMAC_METAL_TILE_KINDS=m1-max \
    WINMAC_LIST_PRIORITY=1; do
    has_vice "$assignment"
done
vice_command play --preset m1-max-performance
has_vice WINMAC_AMBIENT=1
has_vice WINMAC_METALFX_TEMPORAL_CLAMP=0

switches="$root/engine-switches"
printf '%s\n' 'WINMAC_METALFX_FG=0' 'WINMAC_RENDER_SCALE=0.36' 'WINMAC_TEST=with spaces=a=b' > "$switches"
preview=$(vice_command inspect --switches-file "$switches")
grep -qFx "$(printf '1280x720\t464x256\tm1-max-quality\tmetalfx\toff')" <<< "$preview"
grep -qFx 'WINMAC_UPSCALER_MODE=quality' <<< "$preview"
grep -qFx 'WINMAC_TEST=with spaces=a=b' <<< "$preview"
vice_command play --switches-file "$switches"
has_vice WINMAC_RENDER_SCALE=0.36
has_vice 'WINMAC_TEST=with spaces=a=b'
! vice_command check --switches-file "$root/missing" || fail 'ViceMac accepted a missing settings file.'
bindings="$root/Player controls.ini"
printf '[controls]\n' > "$bindings"
vice_command play --preset silicon-pro --vice-pads on --vice-xinput-slot 3 --vice-keys on --vice-mouse on \
    --dualsense off --vice-rumble on --vice-audio off --vice-controls "$bindings"
for setting in WINMAC_HOST_PADS=1 WINMAC_XINPUT_SLOT=3 WINMAC_HOST_KEYS=1 WINMAC_MOUSE_PAD=1 WINMAC_DUALSENSE=0 \
    WINMAC_PAD_RUMBLE=1 WINMAC_AUDIO_FOLLOW_DEFAULT=0 "WINMAC_CONTROLS_FILE=Z:${bindings//\//\\}"; do
    has_vice "$setting"
done
has_vice BRIDGE_DIR=metal
cp -R "$vice/target/metal" "$vice/target/metalbridge-native"
! vice_command check --vice-fg 4 || fail '4x was accepted on a bridge that lacks it.'
printf '%s\n' 'FG factor 4 active:' >> "$vice/target/metalbridge-native/x86_64-unix/winmac_metal.so"
preview=$(vice_command inspect --preset vicemac-standard --vice-fg 4)
grep -qFx "$(printf '1920x1080\t960x544\tvicemac-standard\tmetalfx\t4')" <<< "$preview"
grep -qFx 'METALBRIDGE_VICE_FG4=1' <<< "$preview"
grep -qFx 'WINMAC_METALFX_FG_FACTOR=4' <<< "$preview"
grep -qFx 'WINMAC_METALFX_FG_EXPLICIT=1' <<< "$preview"
! vice_command check --preset vicemac-standard --vice-upscaler fsr4 --vice-fg 4 || fail '4x was accepted with the separate FSR 4 bridge.'
! vice_command check --vice-fg 6 || fail 'A factor the engine does not support was accepted.'
vice_command play --preset silicon-max
has_vice BRIDGE_DIR=metalbridge-native
vice_command play --preset vicemac-standard
has_vice BRIDGE_DIR=unset

scene_dir="$root/Library/Application Support/WinMac/Scenes"
mkdir -p "$scene_dir"
printf 'fixture\n' > "$scene_dir/rush-short-v1.json"
! vice_command benchmark || fail 'Benchmark accepted a missing runner and signature.'
printf 'fixture\n' > "$scene_dir/rush-short-v1.json.sig"
cat > "$vice/tools/macos/benchmark.py" <<'STUB'
import os
import sys
from pathlib import Path

if sys.argv[1] == "--help":
    print("scene or rush-hour")
    sys.exit(0)
assert sys.argv[1] in ("scene", "rush-hour")
standard = sys.argv[1] == "rush-hour"
if not standard:
    assert Path(sys.argv[2]).name == "rush-short-v1.json"
assert "--lock-display" in sys.argv and "--unsigned" not in sys.argv
assert sys.argv[sys.argv.index("--frame-rate") + 1] == "60"
assert Path(sys.argv[sys.argv.index("--exe") + 1]).name == "Test Game.exe"
output = Path(os.environ["HOME"], "benchmark-output").read_text().strip()
expected = {
    "WINMAC_OUTPUT": output, "WINMAC_METAL_DRAWABLE": "1272x686",
    "WINMAC_UPSCALER_MODE": ("quality" if standard else "58%") if output == "1920x1080" else "45%",
    "WINMAC_HDR": "0", "WINMAC_METALFX_FG": "0", "WINMAC_FSR4": "0",
    "WINMAC_FIDELITYFX_METALFX": "temporal", "WINMAC_UPSCALER": "metalfx",
    "WINMAC_CONSOLE": "series-s", "RAYS": "0", "WINMAC_METAL_ANISOTROPY": "4",
    "WINMAC_LIST_PRIORITY": "1",
    "BRIDGE_DIR": "metalbridge-native",
}
for name, value in expected.items():
    assert os.environ.get(name) == value, (name, os.environ.get(name))
assert "WINMAC_RENDER_SIZE" not in os.environ and "WINMAC_RENDER_SCALE" not in os.environ
assert Path(os.environ["WINMAC_BENCHMARK_DIR"]).name == "Benchmarks"
print("Benchmark reached the fixture.")
STUB
printf '%s\n' WINMAC_HDR=1 WINMAC_METALFX_FG=1 WINMAC_OUTPUT=3840x2160 WINMAC_FSR4=1 \
    WINMAC_FIDELITYFX_METALFX=spatial RAYS=1 WINMAC_RENDER_SIZE=560x320 WINMAC_RENDER_SCALE=0.25 > "$switches"
for output in 1280x720 1920x1080 3200x1800; do
    printf '%s\n' "$output" > "$root/benchmark-output"
    grep -qF 'Benchmark reached the fixture.' <<< "$(vice_command benchmark --switches-file "$switches" --vice-aniso 4 --benchmark-output "$output")"
done
printf '%s\n' 1920x1080 > "$root/benchmark-output"
mv "$scene_dir/rush-short-v1.json.sig" "$scene_dir/fixture.sig"
grep -qF 'Benchmark reached the fixture.' <<< "$(vice_command benchmark --benchmark-route standard --switches-file "$switches" --vice-aniso 4 --benchmark-output 1920x1080)"

printf '%s\n' 'VICTORY_OUTPUT=1280x720' 'VICTORY_FFX_SCALE=0.5' > "$switches"
preview=$(bash "$driver" inspect "$root" "$game" controller --switches-file "$switches")
grep -qFx "$(printf '1280x720\t640x360\tzverdvd_eco')" <<< "$preview"
grep -qFx 'VICTORY_FFX_SCALE=0.5' <<< "$preview"
! vice_command check --switches-file "$switches" || fail 'ViceMac accepted a VIctory parameter.'
! vice_command check --vice-crowd '2' || fail 'ViceMac accepted an invalid world setting.'
! vice_command check --vice-scale '75' || fail 'ViceMac accepted an unsupported render percentage.'
printf '%s\n' 'ViceMac presets, FSR fallback, overrides, and isolated launch passed.'

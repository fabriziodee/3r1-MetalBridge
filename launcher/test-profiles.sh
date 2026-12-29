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

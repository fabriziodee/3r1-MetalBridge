#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
source "$src/driver-messages.sh"

[[ $# -ge 4 ]] || fail error.usage 'Usage: metalbridge.sh check|play|describe ENGINE GAME.exe controller|mouse [options]'
action=$1
case "$action" in check|play|describe) ;; *) fail error.action 'Choose check, play, or describe.' ;; esac
engine_argument=$2
game_argument=$3
case "$4" in
    controller) mouse=0; architecture=native ;;
    mouse) mouse=direct; architecture=x86_64 ;;
    *) fail error.input 'Choose controller or mouse.' ;;
esac
shift 4

preset=speed
console=series-s
hdr=off
framegen=auto
dualsense=auto
variant=standard
custom_output=1664x936
custom_render=0.666667
prewarm=0
jobs=''
skip_file=''
while [[ $# -gt 0 ]]; do
    [[ $# -ge 2 ]] || fail error.optionValue "Missing value for $1." "$1"
    case "$1" in
        --preset) preset=$2 ;;
        --console) console=$2 ;;
        --hdr) hdr=$2 ;;
        --framegen) framegen=$2 ;;
        --dualsense) dualsense=$2 ;;
        --variant) variant=$2 ;;
        --output) custom_output=$2 ;;
        --render) custom_render=$2 ;;
        --prewarm) prewarm=$2 ;;
        --jobs) jobs=$2 ;;
        --skip-file) skip_file=$2 ;;
        *) fail error.unknownOption "Unknown option: $1" "$1" ;;
    esac
    shift 2
done
case "$preset" in speed|balanced|quality|recommended|custom|m1-max-quality) ;; *) fail error.preset 'Unknown preset.' ;; esac
case "$console" in series-s|series-x) ;; *) fail error.console 'Choose Series S or Series X.' ;; esac
case "$variant" in standard|stable|diagnostics) ;; *) fail error.variant 'Unknown advanced profile.' ;; esac
for option in "$hdr" "$framegen" "$dualsense"; do
    case "$option" in on|off|auto) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
done
case "$prewarm" in 0|1) ;; *) fail error.prewarm 'Shader preparation must be 0 or 1.' ;; esac
case "$jobs" in ""|1|2|3|4|5|6|7|8) ;; *) fail error.threads 'Shader preparation supports one to eight threads.' ;; esac
case "$custom_output" in 1280x720|1664x936|1920x1080|2560x1440|3840x2160) ;; *) fail error.resolution 'Unsupported output resolution.' ;; esac
case "$custom_render" in 0.5|0.58|0.666667|0.75|1) ;; *) fail error.scale 'Unsupported internal resolution scale.' ;; esac

source "$src/profiles.sh"

[[ $(uname -m) == arm64 ]] || fail error.appleSilicon 'Run MetalBridge natively on an Apple Silicon Mac.'
version=$(sw_vers -productVersion)
[[ ${version%%.*} -ge 27 ]] || fail error.macos 'This ARM64 Wine engine requires macOS 27 or later.'
[[ -n "$engine_argument" ]] || fail error.chooseEngine 'Choose the engine folder.'
engine=$(cd -- "$engine_argument" && pwd -P) || fail error.engineFolder 'The engine folder is unavailable.'
if [[ "$preset" == m1-max-quality ]]; then
    vice_preset="$src/m1-max-quality.txt"
    vice_launcher="$engine/tools/macos/repro-native.sh"
    [[ -x "$vice_launcher" ]] || fail error.viceMacEngine 'Choose a prepared ViceMac checkout.'
    [[ -r "$vice_preset" ]] || fail error.scriptMissing 'The included ViceMac preset is missing.'
    vice_graphics=()
    while IFS= read -r entry || [[ -n "$entry" ]]; do
        case "$entry" in ''|'#'*) continue ;; esac
        [[ "$entry" =~ ^WINMAC_[A-Z0-9_]+= ]] || fail error.scriptMissing 'The included ViceMac preset is invalid.'
        vice_graphics+=("$entry")
    done < "$vice_preset"
    output=$(profile_value WINMAC_OUTPUT "$vice_preset" || true)
    render=$(profile_value WINMAC_UPSCALER_MODE "$vice_preset" || true)
    [[ "$output" =~ ^[0-9]+x[0-9]+$ && "$render" =~ ^[0-9]+%$ ]] ||
        fail error.scriptMissing 'The included ViceMac preset is invalid.'
    render=$(awk -v size="$output" -v scale="$render" 'BEGIN {
        split(size, side, "x"); sub(/%$/, "", scale)
        printf "%dx%d", int(side[1] * scale / 1600 + 0.5) * 16, int(side[2] * scale / 1600 + 0.5) * 16
    }')
    profile=$preset
else
    memory=$(sysctl -n hw.memsize 2>/dev/null || printf 0)
    resolve_profile "$engine" "$memory"
fi
if [[ "$action" == describe ]]; then
    show_profile
    exit 0
fi
game_dir=$(cd -- "$(dirname -- "$game_argument")" && pwd -P) || fail error.gameVolume 'The game volume is unavailable.'
game="$game_dir/$(basename -- "$game_argument")"
[[ -f "$game" && -r "$game" && "$game" == *.exe ]] || fail error.gameFile 'Choose a readable .exe file.'
[[ ${game##*/} != victory.exe ]] || fail error.gameNotEngine 'Choose the game executable. victory.exe is the engine.'
[[ "$game" != *\\* ]] || fail error.pathBackslash 'The path contains a backslash.'
# Some installations expose the executable under exe/ and the assets in its parent.
# Use the existing root entry when available. Leave both directories untouched.
if [[ ${game_dir##*/} == exe && -f "${game_dir%/*}/${game##*/}" &&
      "$game" -ef "${game_dir%/*}/${game##*/}" ]]; then
    game="${game_dir%/*}/${game##*/}"
fi
windows_game="Z:${game//\//\\}"

if [[ "$preset" == m1-max-quality ]]; then
    vice_wine="$engine/target/wine-cx/bin"
    vice_bridge="$engine/target/metal"
    source_engine="$engine/target/x86_64-pc-windows-gnullvm/release/winmac.exe"
    [[ -x "$vice_wine/wine" && -x "$vice_wine/wineserver" &&
       -s "$vice_bridge/x86_64-windows/winmac_metal.dll" && -s "$vice_bridge/x86_64-unix/winmac_metal.so" &&
       ( -s "$engine/target/engine/engine.json" || -s "$source_engine" ) ]] ||
        fail error.viceMacEngine 'Choose a prepared ViceMac checkout.'
    if [[ "$action" == check ]]; then
        show_profile
        exit 0
    fi
    logs="$HOME/Library/Logs/3r1 MetalBridge"
    mkdir -p "$logs"
    session_key=$(printf '%s\n' "$engine" | shasum -a 256 | cut -d ' ' -f 1)
    lock="$logs/vicemac-$session_key.lock"
    /usr/bin/shlock -f "$lock" -p "$$" ||
        fail error.sessionExists 'A session is already running for this engine. Close it before trying again.'
    trap 'rm -f -- "$lock"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    log="$logs/vicemac-$(date +%Y%m%d-%H%M%S)-$$.log"
    vice_build=()
    if [[ -s "$source_engine" && -d "$engine/target/cargo-cache/registry" ]]; then
        vice_build=("CARGO_HOME=$engine/target/cargo-cache" WINMAC_PREBUILT=0)
    fi
    announce status.launching 'Launching with native Metal…'
    if ! (
        set -C
        /usr/bin/env -i HOME="$HOME" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}" \
            PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/opt/homebrew/opt/rustup/bin:$HOME/.cargo/bin" \
            TMPDIR="${TMPDIR:-/tmp}" "${vice_build[@]+"${vice_build[@]}"}" \
            RAYS=0 WINMAC_PACE_32=1 WINMAC_LOG=info "${vice_graphics[@]}" \
            "$vice_launcher" "$game" > "$log" 2>&1
    ); then
        fail error.viceMacLaunch "ViceMac stopped. See $log." "$log"
    fi
    exit 0
fi

manifest="$engine/target/engine/engine.json"
[[ -r "$manifest" && -x "$engine/tools/macos/forjavi-play.sh" ]] ||
    fail error.preparedEngine 'Choose a prepared ARM64 VIctory engine folder.'
wine_path=target/wine-arm64/bin/wine
[[ -x "$engine/$wine_path" && -x "$engine/target/wine-arm64/bin/wineserver" ]] ||
    fail error.wineMissing 'The engine is missing ARM64 Wine.'
case "$architecture" in
    native) runtime=target/arm64ec-pc-windows-msvc/release/victory.exe ;;
    x86_64) runtime=target/x86_64-pc-windows-gnullvm/release/victory.exe ;;
esac
[[ -r "$engine/$runtime" ]] || fail error.runtimeMissing "The engine is missing the $architecture runtime." "$architecture"

state="$HOME/Library/Application Support/3r1 MetalBridge"
engine_key=$( { printf '%s\n' "$engine"; cat "$manifest"; } | shasum -a 256 | cut -d ' ' -f 1)
# The installed package already has a managed Wine prefix and can run in
# place. Externally selected engines retain the existing isolated-copy path.
case "$engine" in
    "$state"/Engines/*/engine) session="${engine%/engine}" ;;
    *) session="$state/$engine_key" ;;
esac
prefix="$session/prefix"
cache="$session/metal-cache"
logs="$HOME/Library/Logs/3r1 MetalBridge"
probe=''
engine_stage=''
lock=''
cleanup() {
    [[ -z "$probe" ]] || rm -rf -- "$probe"
    [[ -z "$engine_stage" ]] || rm -rf -- "$engine_stage"
    [[ -z "$lock" ]] || rm -f -- "$lock"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
run_backend() {
    local backend=$1 profile_prefix=$2 dry_run=$3
    /usr/bin/env -i HOME="$HOME" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}" \
        PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" TMPDIR="${TMPDIR:-/tmp}" \
        WINE="$backend/$wine_path" FORJAVI_WINE=arm64 FORJAVI_EXE="$architecture" \
        FORJAVI_ARM64_PREFIX="$profile_prefix" FORJAVI_DRY_RUN="$dry_run" FORJAVI_NO_BUILD=1 \
        FORJA_LOG_DIR="$logs" FORJA_TAG="$preset" VICTORY_METAL_CACHE="$cache" \
        ZV_TRANSLATE_AHEAD="$prewarm" ZV_TRANSLATE_JOBS="$jobs" ZV_TRANSLATE_SKIP="$skip_file" \
        VICTORY_GPU=metal VICTORY_MOUSE="$mouse" "${graphics[@]}" \
        "$backend/tools/macos/forjavi-play.sh" "$profile" "$windows_game" "$console"
}

if [[ "$prewarm" == 1 ]]; then
    grep -q 'ZV_TRANSLATE_AHEAD' "$engine/tools/macos/forjavi-play.sh" ||
        fail error.prewarmUnsupported 'This engine does not support shader preparation before launch.'
fi
if [[ -n "$skip_file" ]]; then
    # The upstream engine removes this file before and after preparation.
    # Limit it to a private per-launch temporary directory.
    skip_parent=$(cd -- "$(dirname -- "$skip_file")" && pwd -P) || fail error.shaderFolder 'The shader preparation folder is unavailable.'
    temporary_root=$(cd -- "${TMPDIR:-/tmp}" && pwd -P)
    [[ "$skip_parent" == "$temporary_root"/metalbridge-launch.* &&
       "${skip_file##*/}" == skip-shaders && -O "$skip_parent" && ! -L "$skip_file" ]] ||
        fail error.shaderSignal 'Invalid shader skip signal path.'
    skip_file="$skip_parent/skip-shaders"
fi
if [[ "$action" == check ]]; then
    # The upstream dry-run checks the Wine registry marker but starts no process.
    probe=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-check.XXXXXXXX")
    printf '%s\n' 'libcrossarchitecture.dll' > "$probe/system.reg"
    run_backend "$engine" "$probe" 1
    printf '\n%s\n' 'Configuration verified. The check did not start the game.'
    exit 0
fi

mkdir -p "$session" "$logs"
if ! /usr/bin/shlock -f "$session/launch.lock" -p "$$"; then
    fail error.sessionExists 'A session is already running for this engine. Close it before trying again.'
fi
lock="$session/launch.lock"
# Verify the selected installation before copying it or starting Wine.
probe=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-check.XXXXXXXX")
printf '%s\n' 'libcrossarchitecture.dll' > "$probe/system.reg"
run_backend "$engine" "$probe" 1 > "$logs/ultimo-controllo.log" 2>&1 ||
    fail error.preflight "Engine check failed. See $logs/ultimo-controllo.log." "$logs/ultimo-controllo.log"
if [[ ! -d "$session/engine" ]]; then
    announce status.copyingEngine 'Preparing the local engine copy…'
    # Stage beside the final path so a failed copy never becomes a usable installation.
    engine_stage=$(mktemp -d "$session/engine-copy.XXXXXXXX")
    /usr/bin/ditto "$engine" "$engine_stage" || fail error.engineCopy 'Could not copy the engine.'
    mv -- "$engine_stage" "$session/engine"
    engine_stage=''
fi
backend="$session/engine"
if [[ ! -d "$prefix" ]]; then
    announce status.initializingWine 'Initializing Wine…'
    mkdir "$prefix"
    wine="$backend/$wine_path"
    if ! (
        export WINEPREFIX="$prefix" WINEDEBUG=-all
        ZV_NEW_PREFIX=1 "$wine" wineboot --init &&
        "$wine" reg add 'HKLM\Software\Microsoft\Wow64\amd64' /ve /d libcrossarchitecture.dll /f &&
        "$(dirname "$wine")/wineserver" -w
    ) >> "$logs/inizializzazione-wine.log" 2>&1; then
        mv -- "$prefix" "$(mktemp -d "$session/prefix-failed.XXXXXXXX")/prefix"
        fail error.wineInit "Wine initialization failed. See $logs/inizializzazione-wine.log." "$logs/inizializzazione-wine.log"
    fi
fi
announce status.launching 'Launching with native Metal…'
run_backend "$backend" "$prefix" 0

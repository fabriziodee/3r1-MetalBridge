#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
source "$src/driver-messages.sh"

[[ $# -ge 4 ]] || fail error.usage 'Usage: metalbridge.sh check|play|describe|benchmark ENGINE GAME.exe controller|mouse [options]'
action=$1

if [[ "$action" == benchmark-arm64 ]]; then
    [[ $# -eq 4 && "$4" == controller ]] || exit 1
    exec /bin/bash "$src/rush-arm64.sh" "$2" "$3"
fi
case "$action" in check|play|describe|inspect|benchmark) ;; *) fail error.action 'Choose check, play, describe or benchmark.' ;; esac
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
switches_file=''
vice_output=''
vice_scale=''
vice_upscaler=auto
vice_fg=auto
vice_aniso=''
vice_crowd=''
vice_traffic=''
vice_draw=''
vice_mips=''
vice_drawable=preset
vice_keymap=''
vice_aim=1
vice_counter=1
vice_pads=auto
vice_xinput_slot=auto
vice_keys=auto
vice_mouse=auto
vice_rumble=auto
vice_audio=auto
vice_controls=''
benchmark_output=1280x720
benchmark_route=short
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
        --switches-file) switches_file=$2 ;;
        --vice-output) vice_output=$2 ;;
        --vice-scale) vice_scale=$2 ;;
        --vice-upscaler) vice_upscaler=$2 ;;
        --vice-fg) vice_fg=$2 ;;
        --vice-aniso) vice_aniso=$2 ;;
        --vice-crowd) vice_crowd=$2 ;;
        --vice-traffic) vice_traffic=$2 ;;
        --vice-draw) vice_draw=$2 ;;
        --vice-mips) vice_mips=$2 ;;
        --vice-drawable) vice_drawable=$2 ;;
        --vice-keymap) vice_keymap=$2 ;;
        --vice-aim) vice_aim=$2 ;;
        --vice-counter) vice_counter=$2 ;;
        --vice-pads) vice_pads=$2 ;;
        --vice-xinput-slot) vice_xinput_slot=$2 ;;
        --vice-keys) vice_keys=$2 ;;
        --vice-mouse) vice_mouse=$2 ;;
        --vice-rumble) vice_rumble=$2 ;;
        --vice-audio) vice_audio=$2 ;;
        --vice-controls) vice_controls=$2 ;;
        --benchmark-output) benchmark_output=$2 ;;
        --benchmark-route) benchmark_route=$2 ;;
        *) fail error.unknownOption "Unknown option: $1" "$1" ;;
    esac
    shift 2
done
if [[ "$action" == benchmark ]]; then
    preset=m1-max-native
    case "$benchmark_route" in short|standard) ;; *) fail error.benchmarkUnavailable 'Unknown Rush Hour route.' ;; esac
    case "$benchmark_output" in
        1280x720) benchmark_scale=45%; benchmark_present=1920x1080 ;;
        1920x1080)
            benchmark_scale=58%
            [[ "$benchmark_route" != standard ]] || benchmark_scale=quality
            benchmark_present=1920x1080
            ;;
        3200x1800) benchmark_scale=45%; benchmark_present=3200x1800 ;;
        *) fail error.resolution 'Unsupported benchmark resolution.' ;;
    esac
fi
vice_mode=0
case "$preset" in
    speed|balanced|quality|recommended|custom) ;;
    vicemac-standard|m1-max-quality|m1-max-performance|m1-max-detail|m1-max-native|silicon-auto|silicon-base|silicon-pro|silicon-max|silicon-ultra) vice_mode=1 ;;
    *) fail error.preset 'Unknown preset.' ;;
esac
case "$console" in series-s|series-x) ;; *) fail error.console 'Choose Series S or Series X.' ;; esac
case "$variant" in standard|stable|diagnostics) ;; *) fail error.variant 'Unknown advanced profile.' ;; esac
for option in "$hdr" "$dualsense"; do
    case "$option" in on|off|auto) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
done
case "$framegen" in
    on|off|auto|2|3|4) ;;
    *) fail error.graphics 'Invalid frame generation factor.' ;;
esac

case "$prewarm" in 0|1) ;; *) fail error.prewarm 'Shader preparation must be 0 or 1.' ;; esac
case "$jobs" in ""|1|2|3|4|5|6|7|8) ;; *) fail error.threads 'Shader preparation supports one to eight threads.' ;; esac
case "$custom_output" in 1280x720|1664x936|1920x1080|2560x1440|3840x2160) ;; *) fail error.resolution 'Unsupported output resolution.' ;; esac
case "$custom_render" in 0.5|0.58|0.666667|0.75|1) ;; *) fail error.scale 'Unsupported internal resolution scale.' ;; esac

source "$src/profiles.sh"
source "$src/vice-profiles.sh"
source "$src/engine-overrides.sh"

[[ $(uname -m) == arm64 ]] || fail error.appleSilicon 'Run MetalBridge natively on an Apple Silicon Mac.'
version=$(sw_vers -productVersion)
[[ ${version%%.*} -ge 27 ]] || fail error.macos 'This ARM64 Wine engine requires macOS 27 or later.'
[[ -n "$engine_argument" ]] || fail error.chooseEngine 'Choose the engine folder.'
engine=$(cd -- "$engine_argument" && pwd -P) || fail error.engineFolder 'The engine folder is unavailable.'
read_engine_overrides
if [[ "$vice_mode" == 1 ]]; then
    vice_launcher="$engine/tools/macos/repro-native.sh"
    [[ -x "$vice_launcher" ]] || fail error.viceMacEngine 'Choose a prepared 3r1 MetalBridge Native engine folder.'
    validate_vice_options
    resolve_vice_profile "$engine"
else
    memory=$(sysctl -n hw.memsize 2>/dev/null || printf 0)
    resolve_profile "$engine" "$memory"
    graphics+=("${overrides[@]+"${overrides[@]}"}")
    # 3r1 Dynamic Metal Presentation
    presentation="retina"
    retina_graphics=()

    for entry in "${graphics[@]}"; do
        case "$entry" in
            VICTORY_PRESENT_RESOLUTION=*)
                presentation="${entry#*=}"
                ;;
            VICTORY_PRESENT_SCALE=*|VICTORY_PRESENT_FIT=*|VICTORY_METAL_PRESENT_SHARP=*)
                ;;
            *)
                retina_graphics+=("$entry")
                ;;
        esac
    done

    graphics=("${retina_graphics[@]}")

    graphics+=(
        "VICTORY_PRESENT_SCALE=screen"
        "VICTORY_PRESENT_FIT=1"
        "VICTORY_METAL_PRESENT_SHARP=1"
    )

    case "$presentation" in
        1920x1080|2560x1440|3840x2160)
            graphics+=("VICTORY_PRESENT_RESOLUTION=$presentation")
            ;;
        *)
            presentation="retina"
            ;;
    esac

    echo "3r1 MetalBridge Presentation: $presentation" >&2

    # 3r1 MultiFrame Automatic
    case "$framegen" in
        off|on|2|3|4)
            fg_graphics=()

            for entry in "${graphics[@]}"; do
                case "$entry" in
                    VICTORY_FRAMEGEN=*|VICTORY_FRAMEGEN_FACTOR=*|VICTORY_FRAMEGEN_READY=*|VICTORY_FRAMEGEN_PACE=*|VICTORY_FRAMEGEN_EDGE=*|VICTORY_FRAMEGEN_RIM=*) ;;
                    *) fg_graphics+=("$entry") ;;
                esac
            done

            graphics=("${fg_graphics[@]}")

            if [[ "$framegen" != off ]]; then
                fg_factor="$framegen"
                [[ "$fg_factor" != on ]] || fg_factor=2

                graphics+=(
                    "VICTORY_FRAMEGEN=mvfg"
                    "VICTORY_FRAMEGEN_FACTOR=$fg_factor"
                    "VICTORY_FRAMEGEN_READY=1"
                    "VICTORY_FRAMEGEN_PACE=1"
                    "VICTORY_FRAMEGEN_EDGE=1"
                    "VICTORY_FRAMEGEN_RIM=1"
                )
            fi

            echo "3r1 MetalBridge MultiFrame: selected=$framegen" >&2
            ;;
    esac

    output=$(engine_value VICTORY_OUTPUT "${graphics[@]}")
    render=$(engine_value VICTORY_FFX_SCALE "${graphics[@]}")
fi
if [[ "$action" == describe || "$action" == inspect ]]; then
    if [[ "$vice_mode" == 1 ]]; then show_vice_profile; else show_profile; fi
    if [[ "$action" == inspect ]]; then
        if [[ "$vice_mode" == 1 ]]; then
            show_engine_switches RAYS=0 WINMAC_PACE_32=1 WINMAC_LOG=info "${vice_graphics[@]}"
            if vice_has_fg4 "$engine"; then printf '%s\n' 'METALBRIDGE_VICE_FG4=1'; fi
        else
            show_engine_switches VICTORY_GPU=metal "VICTORY_MOUSE=$mouse" \
                "ZV_TRANSLATE_AHEAD=$prewarm" "ZV_TRANSLATE_JOBS=$jobs" "${graphics[@]}"
        fi
    fi
    exit 0
fi
game_dir=$(cd -- "$(dirname -- "$game_argument")" && pwd -P) || fail error.gameVolume 'The game volume is unavailable.'
game="$game_dir/$(basename -- "$game_argument")"
[[ -f "$game" && -r "$game" && "$game" == *.exe ]] || fail error.gameFile 'Choose a readable .exe file.'
[[ ${game##*/} != victory.exe ]] || fail error.gameNotEngine 'The engine is already selected. Choose the executable from your game installation.'
[[ "$game" != *\\* ]] || fail error.pathBackslash 'The path contains a backslash.'
# Some installations expose the executable under exe/ and the assets in its parent.
# Use the existing root entry when available. Leave both directories untouched.
if [[ ${game_dir##*/} == exe && -f "${game_dir%/*}/${game##*/}" &&
      "$game" -ef "${game_dir%/*}/${game##*/}" ]]; then
    game="${game_dir%/*}/${game##*/}"
fi
windows_game="Z:${game//\//\\}"

if [[ "$vice_mode" == 1 ]]; then
    vice_wine="$engine/target/wine-cx/bin"
    bridge_dir=$(vice_bridge_dir "$engine")
    vice_bridge="$engine/target/$bridge_dir"
    source_engine="$engine/target/x86_64-pc-windows-gnullvm/release/winmac.exe"
    [[ -x "$vice_wine/wine" && -x "$vice_wine/wineserver" &&
       -s "$vice_bridge/x86_64-windows/winmac_metal.dll" && -s "$vice_bridge/x86_64-unix/winmac_metal.so" &&
       ( -s "$engine/target/engine/engine.json" || -s "$source_engine" ) ]] ||
        fail error.viceMacEngine 'Choose a prepared 3r1 MetalBridge Native engine folder.'
    if [[ "$action" == check ]]; then
        show_vice_profile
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
    elif [[ -s "$source_engine" && "$bridge_dir" == metalbridge-native ]]; then
        vice_build=(WINMAC_PREBUILT=0)
    fi
    if [[ "$action" == benchmark ]]; then
        runner="$engine/tools/macos/benchmark.py"
        scene="$HOME/Library/Application Support/WinMac/Scenes/rush-short-v1.json"
        report_dir="$HOME/Library/Application Support/3r1 MetalBridge/Benchmarks"
        [[ -r "$runner" ]] || fail error.benchmarkUnavailable 'Rush Hour needs a compatible benchmark runner.'
        bench_course=(rush-hour)
        if [[ "$benchmark_route" == short ]]; then
            [[ -r "$scene" && -r "$scene.sig" ]] ||
                fail error.benchmarkUnavailable 'Rush Hour Short needs the locally installed signed scene.'
            bench_course=(scene "$scene")
        else
            help=$(/usr/bin/python3 "$runner" --help)
            [[ "$help" == *rush-hour* ]] ||
                fail error.benchmarkUnavailable 'Rush Hour Standard needs the updated MetalBridge engine.'
        fi
        bench_graphics=()
        for entry in "${vice_graphics[@]}"; do
            case "$entry" in
                WINMAC_RENDER_SIZE=*|WINMAC_RENDER_SCALE=*|WINMAC_CONTROLS_FILE=*) ;;
                *) bench_graphics+=("$entry") ;;
            esac
        done
        if ! /usr/bin/env -i HOME="$HOME" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}" \
            PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/opt/homebrew/opt/rustup/bin:$HOME/.cargo/bin" \
            TMPDIR="${TMPDIR:-/tmp}" BRIDGE_DIR="$bridge_dir" "${vice_build[@]+"${vice_build[@]}"}" \
            WINMAC_LIST_PRIORITY=1 "${bench_graphics[@]}" RAYS=0 WINMAC_PACE_32=1 WINMAC_LOG=info \
            WINMAC_OUTPUT="$benchmark_output" WINMAC_UPSCALER_MODE="$benchmark_scale" \
            WINMAC_PRESENT_MAX="$benchmark_present" WINMAC_METAL_DRAWABLE=1272x686 WINMAC_CONSOLE=series-s \
            WINMAC_HDR=0 WINMAC_METALFX_FG=0 WINMAC_FSR4=0 WINMAC_UPSCALER=metalfx \
            WINMAC_FIDELITYFX_METALFX=temporal WINMAC_BENCHMARK_DIR="$report_dir" \
            /usr/bin/python3 -u "$runner" "${bench_course[@]}" --from-env --lock-display --frame-rate 60 \
            --name "MetalBridge" --exe "$game"; then
            fail error.benchmarkFailed 'Rush Hour did not produce a valid score. See the run details.'
        fi
        exit 0
    fi
    bridge_env=()
    case "$(vice_value WINMAC_FSR4)" in
        1|412) ;; # The engine resolves its separately installed FSR 4 bridge.
        *) bridge_env=("BRIDGE_DIR=$bridge_dir") ;;
    esac
    announce status.viceMacLog "3r1 MetalBridge Native log at $log" "$log"
    if ! (
        set -C
        /usr/bin/env -i HOME="$HOME" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}" \
            PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/opt/homebrew/opt/rustup/bin:$HOME/.cargo/bin" \
            TMPDIR="${TMPDIR:-/tmp}" "${bridge_env[@]+"${bridge_env[@]}"}" "${vice_build[@]+"${vice_build[@]}"}" \
            RAYS=0 WINMAC_PACE_32=1 WINMAC_LOG=info "${vice_graphics[@]}" \
            "$vice_launcher" "$game" > "$log" 2>&1
    ); then
        fail error.viceMacLaunch "3r1 MetalBridge Native stopped. See $log." "$log"
    fi
    exit 0
fi

manifest="$engine/target/engine/engine.json"
[[ -r "$manifest" && -x "$engine/tools/macos/forjavi-play.sh" ]] ||
    fail error.preparedEngine 'Choose a prepared 3r1 MetalBridge ARM64 engine folder.'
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
save_lock=''
cleanup() {
    [[ -z "$probe" ]] || rm -rf -- "$probe"
    [[ -z "$engine_stage" ]] || rm -rf -- "$engine_stage"
    [[ -z "$lock" ]] || rm -f -- "$lock"
    [[ -z "$save_lock" ]] || rm -f -- "$save_lock"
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
# 3r1 Persistent Savegames
if [[ "$session" == "$state/Engines/0.7.0-arm64" ]]; then
    persistent="$state/MultiFrame-Persistent/saves"
    save_dir="$prefix/drive_c/users/crossover/AppData/Local/victory/data/7952987A/saves"

    [[ -d "$persistent" && ! -L "$persistent" ]] || {
        echo "STOP: persistent savegames unavailable" >&2
        exit 1
    }

    if [[ -L "$save_dir" ]]; then
        [[ "$(readlink "$save_dir")" == "$persistent" ]] || {
            echo "STOP: unexpected savegame link" >&2
            exit 1
        }
    elif [[ -e "$save_dir" ]]; then
        echo "STOP: existing local saves require migration" >&2
        exit 1
    else
        mkdir -p "$(dirname "$save_dir")"
        ln -s "$persistent" "$save_dir"
    fi

    shared_lock="$state/MultiFrame-Persistent/savegame.lock"

    if ! /usr/bin/shlock -f "$shared_lock" -p "$$"; then
        echo "STOP: persistent savegames already in use" >&2
        exit 1
    fi

    save_lock="$shared_lock"

    echo "3r1 MetalBridge Savegames: exclusive access acquired" >&2

    echo "3r1 MetalBridge Savegames: connected" >&2
fi

announce status.launching 'Launching with native Metal…'
run_backend "$backend" "$prefix" 0

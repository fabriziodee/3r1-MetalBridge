#!/bin/bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

[[ $# -ge 4 ]] || fail 'Uso: metalbridge.sh check|play|describe MOTORE ESEGUIBILE.exe controller|mouse [opzioni]'
action=$1
case "$action" in check|play|describe) ;; *) fail 'Seleziona check, play o describe.' ;; esac
engine_argument=$2
game_argument=$3
case "$4" in
    controller) mouse=0; architecture=native ;;
    mouse) mouse=direct; architecture=x86_64 ;;
    *) fail 'Seleziona controller o mouse.' ;;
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
    [[ $# -ge 2 ]] || fail "Manca il valore per $1."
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
        *) fail "Opzione sconosciuta: $1" ;;
    esac
    shift 2
done
case "$preset" in speed|balanced|quality|recommended|custom) ;; *) fail 'Preset sconosciuto.' ;; esac
case "$console" in series-s|series-x) ;; *) fail 'Seleziona Series S oppure Series X.' ;; esac
case "$variant" in standard|stable|diagnostics) ;; *) fail 'Profilo avanzato sconosciuto.' ;; esac
for option in "$hdr" "$framegen" "$dualsense"; do
    case "$option" in on|off|auto) ;; *) fail 'Opzione grafica non valida.' ;; esac
done
case "$prewarm" in 0|1) ;; *) fail 'Il valore di prewarm deve essere 0 o 1.' ;; esac
case "$jobs" in ""|1|2|3|4|5|6|7|8) ;; *) fail 'La preparazione shader supporta da uno a otto thread.' ;; esac
case "$custom_output" in 1280x720|1664x936|1920x1080|2560x1440|3840x2160) ;; *) fail 'Risoluzione non supportata.' ;; esac
case "$custom_render" in 0.5|0.58|0.666667|0.75|1) ;; *) fail 'Scala interna non supportata.' ;; esac

source "$(cd -- "$(dirname -- "$0")" && pwd -P)/profiles.sh"

[[ $(uname -m) == arm64 ]] || fail 'Avvia MetalBridge su un Mac Apple Silicon, in modalità nativa.'
version=$(sw_vers -productVersion)
[[ ${version%%.*} -ge 27 ]] || fail 'Questo motore Wine ARM64 richiede macOS 27 o successivo.'
[[ -n "$engine_argument" ]] || fail 'Seleziona la cartella del motore.'
engine=$(cd -- "$engine_argument" && pwd -P) || fail 'La cartella del motore non è disponibile.'
memory=$(sysctl -n hw.memsize 2>/dev/null || printf 0)
resolve_profile "$engine" "$memory"
if [[ "$action" == describe ]]; then
    show_profile
    exit 0
fi
game_dir=$(cd -- "$(dirname -- "$game_argument")" && pwd -P) || fail 'Il volume del gioco non è disponibile.'
game="$game_dir/$(basename -- "$game_argument")"
[[ -f "$game" && -r "$game" && "$game" == *.exe ]] || fail 'Seleziona un eseguibile .exe leggibile.'
[[ ${game##*/} != victory.exe ]] || fail 'Seleziona l’eseguibile del gioco. victory.exe è il motore.'
[[ "$game" != *\\* ]] || fail 'Il percorso contiene una barra inversa.'
# Some installations expose the executable under exe/ and the assets in its parent.
# Use the existing root entry when available. Leave both directories untouched.
if [[ ${game_dir##*/} == exe && -f "${game_dir%/*}/${game##*/}" &&
      "$game" -ef "${game_dir%/*}/${game##*/}" ]]; then
    game="${game_dir%/*}/${game##*/}"
fi
windows_game="Z:${game//\//\\}"

manifest="$engine/target/engine/engine.json"
[[ -r "$manifest" && -x "$engine/tools/macos/forjavi-play.sh" ]] ||
    fail 'Seleziona la cartella di un motore VIctory già preparato per ARM64.'
wine_path=target/wine-arm64/bin/wine
[[ -x "$engine/$wine_path" && -x "$engine/target/wine-arm64/bin/wineserver" ]] ||
    fail 'Nel motore manca Wine ARM64.'
case "$architecture" in
    native) runtime=target/arm64ec-pc-windows-msvc/release/victory.exe ;;
    x86_64) runtime=target/x86_64-pc-windows-gnullvm/release/victory.exe ;;
esac
[[ -r "$engine/$runtime" ]] || fail "Il motore non include il runtime $architecture."

state="$HOME/Library/Application Support/3r1 MetalBridge"
engine_key=$( { printf '%s\n' "$engine"; cat "$manifest"; } | shasum -a 256 | cut -d ' ' -f 1)
session="$state/$engine_key"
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
        fail 'Questo motore non supporta la preparazione anticipata degli shader.'
fi
if [[ -n "$skip_file" ]]; then
    # The upstream engine removes this file before and after preparation.
    # Limit it to a private per-launch temporary directory.
    skip_parent=$(cd -- "$(dirname -- "$skip_file")" && pwd -P) || fail 'Cartella shader non disponibile.'
    temporary_root=$(cd -- "${TMPDIR:-/tmp}" && pwd -P)
    [[ "$skip_parent" == "$temporary_root"/metalbridge-launch.* &&
       "${skip_file##*/}" == skip-shaders && -O "$skip_parent" && ! -L "$skip_file" ]] ||
        fail 'Percorso del segnale shader non valido.'
    skip_file="$skip_parent/skip-shaders"
fi
if [[ "$action" == check ]]; then
    # The upstream dry-run checks the Wine registry marker but starts no process.
    probe=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-check.XXXXXXXX")
    printf '%s\n' 'libcrossarchitecture.dll' > "$probe/system.reg"
    run_backend "$engine" "$probe" 1
    printf '\n%s\n' 'Configurazione verificata. La prova non avvia il gioco.'
    exit 0
fi

mkdir -p "$session" "$logs"
if ! /usr/bin/shlock -f "$session/launch.lock" -p "$$"; then
    fail 'Esiste già una sessione per questo motore. Chiudila prima di riprovare.'
fi
lock="$session/launch.lock"
# Verify the selected installation before copying it or starting Wine.
probe=$(mktemp -d "${TMPDIR:-/tmp}/metalbridge-check.XXXXXXXX")
printf '%s\n' 'libcrossarchitecture.dll' > "$probe/system.reg"
run_backend "$engine" "$probe" 1 > "$logs/ultimo-controllo.log" 2>&1 ||
    fail "Controllo del motore non riuscito. Consulta $logs/ultimo-controllo.log"
if [[ ! -d "$session/engine" ]]; then
    printf '%s\n' 'MetalBridge: Preparazione della copia locale del motore…'
    # Stage beside the final path so a failed copy never becomes a usable installation.
    engine_stage=$(mktemp -d "$session/engine-copy.XXXXXXXX")
    /usr/bin/ditto "$engine" "$engine_stage" || fail 'Copia del motore non riuscita.'
    mv -- "$engine_stage" "$session/engine"
    engine_stage=''
fi
backend="$session/engine"
if [[ ! -d "$prefix" ]]; then
    printf '%s\n' 'MetalBridge: Inizializzazione di Wine…'
    mkdir "$prefix"
    wine="$backend/$wine_path"
    if ! (
        export WINEPREFIX="$prefix" WINEDEBUG=-all
        ZV_NEW_PREFIX=1 "$wine" wineboot --init &&
        "$wine" reg add 'HKLM\Software\Microsoft\Wow64\amd64' /ve /d libcrossarchitecture.dll /f &&
        "$(dirname "$wine")/wineserver" -w
    ) >> "$logs/inizializzazione-wine.log" 2>&1; then
        mv -- "$prefix" "$(mktemp -d "$session/prefix-failed.XXXXXXXX")/prefix"
        fail "Inizializzazione Wine non riuscita. Consulta $logs/inizializzazione-wine.log."
    fi
fi
printf 'MetalBridge: Avvio di %s con Metal nativo…\n' "$preset"
run_backend "$backend" "$prefix" 0

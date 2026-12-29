#!/bin/bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

[[ $# == 4 ]] || fail 'Uso: metalbridge.sh check|play CARTELLA_MOTORE ESEGUIBILE.exe controller|mouse'
action=$1
case "$action" in check|play) ;; *) fail 'Seleziona check o play.' ;; esac
case "$4" in
    controller) mouse=0; architecture=native ;;
    mouse) mouse=direct; architecture=x86_64 ;;
    *) fail 'Seleziona controller o mouse.' ;;
esac

[[ $(uname -m) == arm64 ]] || fail 'Avvia MetalBridge su un Mac Apple Silicon, in modalità nativa.'
version=$(sw_vers -productVersion)
[[ ${version%%.*} -ge 27 ]] || fail 'Questo motore Wine ARM64 richiede macOS 27 o successivo.'
engine=$(cd -- "$2" && pwd -P) || fail 'La cartella del motore non è disponibile.'
game_dir=$(cd -- "$(dirname -- "$3")" && pwd -P) || fail 'Il volume del gioco non è disponibile.'
game="$game_dir/$(basename -- "$3")"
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
        FORJA_LOG_DIR="$logs" VICTORY_METAL_CACHE="$cache" \
        VICTORY_GPU=metal VICTORY_FFX_SCALE=896x504 VICTORY_OUTPUT=1664x936 \
        VICTORY_UI_SIZE=1664x936 VICTORY_MOUSE="$mouse" \
        "$backend/tools/macos/forjavi-play.sh" zverdvd_eco "$windows_game" series-s
}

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
    printf '%s\n' 'Preparazione della copia locale del motore…'
    # Stage beside the final path so a failed copy never becomes a usable installation.
    engine_stage=$(mktemp -d "$session/engine-copy.XXXXXXXX")
    /usr/bin/ditto "$engine" "$engine_stage" || fail 'Copia del motore non riuscita.'
    mv -- "$engine_stage" "$session/engine"
    engine_stage=''
fi
backend="$session/engine"
if [[ ! -d "$prefix" ]]; then
    printf '%s\n' 'Inizializzazione di Wine…'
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
printf '%s\n' 'Avvio di Speed con Metal nativo…'
run_backend "$backend" "$prefix" 0

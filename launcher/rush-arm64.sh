#!/bin/bash
set -euo pipefail

REPORTER="$(cd -- "$(dirname -- "$0")" && pwd -P)/rush-report.py"
test -f "$REPORTER"
WATCHDOG="$(dirname "$REPORTER")/rush-watchdog.py"
test -f "$WATCHDOG"

ENGINE="$1"
GAME="$2"

STATE="$HOME/Library/Application Support/3r1 MetalBridge"
PREFIX="$STATE/Engines/0.7.0-arm64/prefix"
SAVES="$STATE/MultiFrame-Persistent/saves"
ROOT="$STATE/Benchmarks/ARM64"
TEMPLATE="$ROOT/Template"

[[ "$ENGINE" == "$STATE/Engines/0.7.0-arm64/engine" ]]
test -f "$GAME"
test -d "$PREFIX"
test -d "$SAVES"
test ! -L "$SAVES"
test -d "$TEMPLATE/storage"
test -d "$TEMPLATE/temp"

if pgrep -if 'victory\.exe|winmac\.exe' >/dev/null; then
    echo "STOP: close the game before benchmarking"
    exit 1
fi

LOCK="$STATE/Engines/0.7.0-arm64/launch.lock"
SAVELOCK="$STATE/MultiFrame-Persistent/savegame.lock"

owned_lock=''
owned_save=''

cleanup() {
    [[ -z "$owned_save" ]] || rm -f "$owned_save"
    [[ -z "$owned_lock" ]] || rm -f "$owned_lock"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

/usr/bin/shlock -f "$LOCK" -p "$$" || exit 1
owned_lock="$LOCK"

/usr/bin/shlock -f "$SAVELOCK" -p "$$" || exit 1
owned_save="$SAVELOCK"

RUN="$(mktemp -d "$ROOT/run.XXXXXXXX")"
DATA="$RUN/data/7952987A"

mkdir -p "$DATA"

ditto "$SAVES" "$DATA/saves"
ditto "$TEMPLATE/storage" "$DATA/storage"
ditto "$TEMPLATE/temp" "$DATA/temp"

if [[ -n "$(find "$RUN/data" -type l -print)" ]]; then
    echo "STOP: unsafe benchmark data"
    exit 1
fi

diff -qr "$SAVES" "$DATA/saves"

touch "$RUN/data/.victory-rush-copy"

printf '%s\n' "$RUN" > "$ROOT/Latest.path"

DATA_WIN="Z:$(printf '%s' "$RUN/data" | tr '/' '\\')"
GAME_WIN="Z:$(printf '%s' "$GAME" | tr '/' '\\')"

echo "Rush Hour ARM64: 150 seconds / 1080p"
echo "Frame Generation: OFF"
echo "Benchmark directory: $RUN"

cd "$ENGINE"

RC=0

/usr/bin/python3 "$WATCHDOG" /usr/bin/caffeinate -i /usr/bin/env -i \
HOME="$HOME" \
USER="$(id -un)" \
PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" \
TMPDIR="${TMPDIR:-/tmp}" \
FORJAVI_WINE=arm64 \
FORJAVI_EXE=native \
FORJAVI_ARM64_PREFIX="$PREFIX" \
FORJAVI_DRY_RUN=0 \
FORJAVI_NO_BUILD=1 \
FORJA_TAG=benchmark \
FORJA_LOG_DIR="$RUN" \
ZV_TRANSLATE_AHEAD=0 \
VICTORY_RUSH=1 \
VICTORY_RUSH_EXIT=1 \
VICTORY_RUSH_SETTLE=15 \
VICTORY_RUSH_CLOCK=game \
VICTORY_RUSH_PRESS_HOLD=1 \
VICTORY_EXIT_BY_HOST=1 \
VICTORY_KEYS=menu:Enter \
VICTORY_DATA_DIR="$DATA_WIN" \
VICTORY_OUTPUT=1920x1080 \
VICTORY_UI_SIZE=1920x1080 \
VICTORY_FFX_SCALE=0.666667 \
VICTORY_PRESENT_RESOLUTION=1920x1080 \
VICTORY_FRAMEGEN= \
VICTORY_MOUSE=0 \
/bin/bash tools/macos/forjavi-play.sh \
zverdvd "$GAME_WIN" series-s || RC=$?

echo "Benchmark exit code: $RC"



REPORT_RC=0
/usr/bin/python3 "$REPORTER" "$RUN" "$RC" || REPORT_RC=$?

if [[ "$RC" -ne 0 ]]; then
    exit "$RC"
fi

exit "$REPORT_RC"

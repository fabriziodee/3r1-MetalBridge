#!/bin/bash
# Installs a ready-made engine (Wine, victory.exe, the Metal bridge and the scripts) without Terminal, for ZverDVD's Setup:
#   tools/macos/install-engine.sh --to <folder> --version <x.y.z> --dmg <Game Porting Toolkit .dmg> --wine-folder <folder>
#       [--wine arm64|rosetta] [--from <address of the folder with the engine> | --archive <the engine .tar.xz>]
#   tools/macos/install-engine.sh --look <.dmg> [--wine arm64|rosetta]
#       says "TOOLKIT ok|old|other|broken <version>" of a Game Porting Toolkit, by what is in it, and changes nothing.
# The engine is ZverDVD-engine-<version>-<wine>.tar.xz with its .sha256. There is no address of ours in here: without --from
# or --archive it ends. Apple's files are not in the engine: they are copied from the player's own .dmg.
# A stopped download (TERM, the network) leaves a .part, and the next one goes on from it. The new engine is unpacked
# beside the old and started there once, in a Wine folder of its own; only then does it take the old one's place, which is
# kept as <folder>.previous. So whatever goes wrong, the engine that was there still is: after a Mac that went off between the
# two moves, this script and ZverDVD put the previous one back when they next start. The Wine folder with the player's
# data is made if there is none, and otherwise not touched.
# For the app: "STEP <n> 5 <text>", "PROGRESS <percent>" and, before exit 1, "ERROR <word>" with an "error:" line for people.
# After WinMac's tools/macos/install-engine.sh (GPL-3.0-or-later; NOTICE.txt).
set -euo pipefail
to='' version='' dmg='' folder='' wine='' from='' archive='' look=''
while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || { sed -n '2,6p' "$0" >&2; exit 2; }
    case $1 in
        --to) to=$2 ;; --version) version=$2 ;; --dmg) dmg=$2 ;; --wine-folder) folder=$2 ;; --wine) wine=$2 ;;
        --from) from=${2%/} ;; --archive) archive=$2 ;; --look) look=$2 ;;
        *) sed -n '2,6p' "$0" >&2; exit 2 ;;
    esac
    shift 2
done
fail() { echo "ERROR $1"; shift; echo "error: $*"; exit 1; }
step() { echo "STEP $1 5 $2"; }
major=$(sw_vers -productVersion | cut -d. -f1)
if [ -z "$wine" ]; then if [ "$major" -ge 27 ]; then wine=arm64; else wine=rosetta; fi; fi
case $wine in arm64|rosetta) ;; *) echo "--wine: arm64 or rosetta" >&2; exit 2 ;; esac

work='' outer='' inner='' redist='' child='' server='' cache=''
cleanup() {
    # (A second stop must not cut this short.)
    trap '' TERM INT HUP
    if [ -n "$child" ]; then
        # Waited for: what still reads an image or writes into the work folder would keep both from going.
        kill "$child" 2>/dev/null || true
        local n=0
        while kill -0 "$child" 2>/dev/null && [ "$n" -lt 25 ]; do sleep 0.2; n=$((n + 1)); done
        [ "$n" -lt 25 ] || kill -9 "$child" 2>/dev/null || true
        wait "$child" 2>/dev/null || true
    fi
    # (A trial cut short: its Wine is told to go before its folder does.)
    [ -z "$server" ] || WINEPREFIX=$pfx "$server" -k 2>/dev/null || true
    detach "$inner"; detach "$outer"
    [ -z "$work" ] || rm -rf "${work:?}"
}
# Takes an image off a folder of ours. (One the player has open in Finder is mounted elsewhere, and stays.)
detach() {
    [ -n "$1" ] || return 0
    local n
    for n in 1 2 3; do
        # (Not grep -q: it may end before mount does, which counts as "not there" here.)
        mount | grep -F " on $1 (" >/dev/null || break
        if [ "$n" -lt 3 ]; then hdiutil detach -quiet "$1" 2>/dev/null || sleep 1; else hdiutil detach -quiet -force "$1" 2>/dev/null || true; fi
    done
    rmdir "$1" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 143' TERM INT HUP
# `limited <seconds> <command...>`: runs it so that a stop is taken at once, and ends it when its time is over (exit 124).
limited() {
    local left=$(($1 * 5)) rc=0; shift
    "$@" & child=$!
    while kill -0 "$child" 2>/dev/null; do
        [ "$left" -gt 0 ] || { kill "$child" 2>/dev/null; sleep 2; kill -9 "$child" 2>/dev/null; child=''; return 124; }
        left=$((left - 1)); sleep 0.2
    done
    wait "$child" || rc=$?
    child=''; return $rc
}

# Mounts a .dmg of Apple's and the image in it, and sets `kind`: ok, old, other, broken.
converter=lib/external/D3DMetal.framework/Versions/A/Resources/libmetalirconverter.dylib
# `attach <image> <folder>`: mounts it there and sets `at` to where it is: an image that is mounted already stays where it was.
# Three tries: now and then a good image is not mounted at the first, and "broken" would be said of it.
attach() {
    local try
    for try in 1 2 3; do
        [ "$try" = 1 ] || sleep 1
        if attach_once "$1" "$2"; then return 0; fi
        hdiutil detach -quiet "$2" 2>/dev/null || true
    done
    echo "hdiutil: $(tr '\n' ' ' < "$words" | cut -c1-300)" >&2
    rm -f "${words:?}"
    return 1
}
attach_once() {
    local said i=0 p
    [ -n "${words:-}" ] || words=$(mktemp "${TMPDIR:-/tmp}/zverdvd-gptk.XXXXXX")
    said=$(mktemp "${TMPDIR:-/tmp}/zverdvd-gptk.XXXXXX"); at=''
    hdiutil attach -plist -nobrowse -readonly -mountpoint "$2" "$1" </dev/null > "$said" 2> "$words" || { rm -f "${said:?}"; return 1; }
    while [ "$i" -lt 16 ]; do
        p=$(/usr/bin/plutil -extract "system-entities.$i.mount-point" raw -o - "$said" 2>/dev/null) && { at=$p; break; }
        i=$((i + 1))
    done
    rm -f "${said:?}"
    [ -d "$at" ] || return 1
    rm -f "${words:?}"; words=''
}
open_toolkit() {
    kind=broken
    local at
    outer=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/zverdvd-gptk.XXXXXX")" && pwd -P)
    inner=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/zverdvd-gptk.XXXXXX")" && pwd -P)
    attach "$1" "$outer" || return 0
    kind=other
    local image=''
    for image in "$at"/Evaluation*.dmg; do break; done
    [ -f "$image" ] || return 0
    kind=broken
    attach "$image" "$inner" || return 0
    redist=$at/redist
    kind=other
    [ -d "$redist/lib/external/D3DMetal.framework" ] || return 0
    # What the Wine needs is looked for in the files, not in the name: the converter (4.0 beta 3 and newer) and, for the ARM64
    # Wine, its arm64 half and Apple's translator (4.0 beta 4 and newer).
    kind=old
    [ -f "$redist/$converter" ] || return 0
    if [ "$wine" = arm64 ]; then
        # (Not `lipo`: on a Mac without the developer tools it is a stand-in that asks to install them.)
        case "$(/usr/bin/file -b "$redist/$converter")" in *arm64*) ;; *) return 0 ;; esac
        [ -d "$redist/lib/external/CrossArchitecture.framework" ] || return 0
        # (Its two halves within Wine come from the same place.)
        [ -f "$redist/lib/wine/aarch64-unix/libcrossarchitecture.so" ] && [ -f "$redist/lib/wine/aarch64-windows/libcrossarchitecture.dll" ] || return 0
    fi
    kind=ok
}
if [ -n "$look" ]; then
    [ -f "$look" ] || { echo "TOOLKIT broken"; exit 0; }
    open_toolkit "$look"
    # (Only the name says which one it is: Game_Porting_Toolkit_4.0_beta_4.dmg.)
    echo "TOOLKIT $kind $(basename "$look" .dmg | sed -nE 's/^Game_Porting_Toolkit_([0-9][0-9.]*)(_beta_([0-9]+))?.*$/\1 \2/p' | sed -E 's/_beta_/beta /; s/ +$//')"
    exit 0
fi

case $to in /?*) ;; *) echo "--to: a full path" >&2; exit 2 ;; esac
case $folder in /?*) ;; *) echo "--wine-folder: a full path" >&2; exit 2 ;; esac
# (An update puts the engine aside with all that is in it.)
case $folder/ in "$to"/*) echo "--wine-folder: not within --to" >&2; exit 2 ;; esac
[ -n "$version" ] && [ -n "$dmg" ] || { sed -n '2,6p' "$0" >&2; exit 2; }
[ "$(uname -m)" = arm64 ] || fail mac "this needs a Mac with Apple silicon"
[ "$major" -ge 15 ] || fail macos "this needs macOS 15 or newer"
[ "$wine" = rosetta ] || [ "$major" -ge 27 ] || fail macos "the ARM64 Wine needs macOS 27 or newer"
[ "$wine" = arm64 ] || arch -x86_64 /usr/bin/true 2>/dev/null || fail rosetta "Rosetta 2 is not installed"
game_runs() { pgrep -f 'victory\.exe (run|translate) ' >/dev/null; }
! game_runs || fail running "the game is running"
[ -f "$dmg" ] || fail toolkit "no Game Porting Toolkit at $dmg"
# Never over something that is not an engine of ours: a checkout, someone's folder.
[ ! -e "$to" ] || { [ -f "$to/target/engine/engine.json" ] && [ ! -e "$to/.git" ]; } || fail folder "$to is there and is no ready-made engine: it is left as it is"
mkdir -p "$(dirname "$to")" "$(dirname "$folder")"
# What a Mac that went off in the middle of the last step left: the engine set aside, and none in its place.
if [ ! -e "$to" ] && [ -f "$to.previous/target/engine/engine.json" ]; then mv "$to.previous" "$to" || fail folder "the engine could not be put back"; fi
# (And its work folders; not those of today, one of which may be at work.)
find "$(dirname "$to")" -maxdepth 1 -type d -name "$(basename "$to").new.??????" -mtime +0 -exec rm -rf {} + 2>/dev/null || true
# (Nor a Wine folder of which not all was there: one that is whole has the folder's own name.)
find "$(dirname "$folder")" -maxdepth 1 -type d -name "$(basename "$folder").new.[0-9]*" -mtime +0 -exec rm -rf {} + 2>/dev/null || true
free=$(df -Pk "$(dirname "$to")" | awk 'NR == 2 {print int($4 / 1048576)}')
[ "$free" -ge 4 ] || fail space "4 GB of free space are needed, and there are $free"

good_sum() { [[ $1 =~ ^[0-9a-f]{64}$ ]] || fail checksum "the .sha256 could not be read"; }

step 1 "Downloading"
name=ZverDVD-engine-$version-$wine.tar.xz
if [ -n "$archive" ]; then
    [ -f "$archive" ] && [ -f "$archive.sha256" ] || fail archive "no engine at $archive, or no .sha256 beside it"
    want=$(cut -c1-64 "$archive.sha256")
else
    [ -n "$from" ] || fail address "no address to download the engine from"
    cache=$HOME/Library/Caches/ZverDVD/engine
    mkdir -p "$cache"
    # Tried again here and not by curl's --retry: with it the curl of macOS 27.3 (8.14.1) ends with 0 after an error it does not
    # try again, a refused connection among them, and half an engine would pass for a whole one.
    passing() { case $1 in 5|6|7|16|18|28|35|52|55|56|92|95|97) return 0 ;; 22) case $2 in 408|429|5??) return 0 ;; esac ;; esac; return 1; }
    for try in 1 2 3 4; do
        rc=0; want=$(curl --proto '=https,file' --proto-redir '=https' -fsSL -w '\n%{http_code}' --connect-timeout 20 --max-time 120 "$from/$name.sha256") || rc=$?
        [ "$rc" != 0 ] && [ "$try" -lt 4 ] && passing "$rc" "${want##*$'\n'}" || break
        sleep 2
    done
    # (The server is there and the engine is not: nothing is wrong with the player's connection. 37: the same of a folder.)
    absent() { case $1 in 22) case $2 in 404|410) return 0 ;; esac ;; 37) return 0 ;; esac; return 1; }
    ! absent "$rc" "${want##*$'\n'}" || fail missing "there is no $name at that address"
    [ "$rc" = 0 ] || fail network "$name.sha256 could not be reached (curl $rc)"
    want=${want:0:64}
    # (Before it is used in a name: a server may answer with a page of its own.)
    good_sum "$want"
    archive=$cache/$name
    if ! { [ -f "$archive" ] && [ "$(shasum -a 256 "$archive" | cut -c1-64)" = "$want" ]; }; then
        size=$(curl --proto '=https,file' --proto-redir '=https' -fsSLI --connect-timeout 20 --max-time 60 "$from/$name" | tr -d '\r' | awk 'tolower($1) == "content-length:" {n = $2} END {print n + 0}') || size=0
        # (Named by its sha256: what is here of another engine is not gone on with.)
        part=$archive.${want:0:16}.part
        fetch() {
            local rc try=0 had now
            # (Four tries that bring nothing: one that brought some more begins the count anew.)
            while :; do
                had=$(stat -f %z "$part" 2>/dev/null || echo 0)
                rc=0; fetch_once || rc=$?
                now=$(stat -f %z "$part" 2>/dev/null || echo 0)
                if [ "$now" -gt "$had" ]; then try=1; else try=$((try + 1)); fi
                [ "$rc" != 0 ] && [ "$try" -lt 4 ] && passing "$rc" "$(cat "$cache/answer")" || break
                sleep 2
            done
            return $rc
        }
        fetch_once() {
            local rc=0 now
            # (A connection that says nothing for a minute is over.)
            curl --proto '=https,file' --proto-redir '=https' -fsSL --connect-timeout 20 --speed-limit 1 --speed-time 60 \
                -w '%{http_code}' -C - -o "$part" "$from/$name" > "$cache/answer" & child=$!
            while kill -0 "$child" 2>/dev/null; do
                sleep 0.5
                now=$(stat -f %z "$part" 2>/dev/null || echo 0)
                [ "$size" -le 0 ] || echo "PROGRESS $((now * 100 / size))"
            done
            wait "$child" || rc=$?
            child=''; return $rc
        }
        # (All of it is here already, and only the last step was missed: curl would be refused the rest of nothing.)
        have=$(stat -f %z "$part" 2>/dev/null || echo 0)
        if [ "$size" -le 0 ] || [ "$have" -lt "$size" ]; then
            rc=0; fetch || rc=$?
            # What is here cannot be gone on with (the server cannot, or says there is nothing after it): once more, from the
            # beginning. Any other refusal leaves it for the next time.
            if [ -s "$part" ] && { [ "$rc" = 33 ] || [ "$rc" = 36 ] || { [ "$rc" = 22 ] && [ "$(cat "$cache/answer")" = 416 ]; }; }; then
                rm -f "${part:?}"
                rc=0; fetch || rc=$?
            fi
            [ "$rc" != 23 ] || fail space "the download could not be written"
            ! absent "$rc" "$(cat "$cache/answer")" || fail missing "there is no $name at that address, only its .sha256"
            [ "$rc" = 0 ] || fail network "the download stopped (curl $rc)"
        fi
        mv -f "$part" "$archive"
    fi
fi

step 2 "Checking"
good_sum "$want"
if [ "$(shasum -a 256 "$archive" | cut -c1-64)" != "$want" ]; then
    # Not gone on from the next time: whatever is wrong with it is within what is here. (Of ours only: --archive's stays.)
    [ -z "$cache" ] || mv -f "$archive" "$archive.damaged"
    fail checksum "the engine is not the one its .sha256 names"
fi

step 3 "Unpacking"
work=$(mktemp -d "$to.new.XXXXXX")
new=$work/engine
mkdir "$new"
limited 900 tar -xf "$archive" -C "$new" --strip-components 1 || fail archive "the engine could not be unpacked"
json=$new/target/engine/engine.json
of() { /usr/bin/plutil -extract "$1" raw -o - "$json" 2>/dev/null || true; }
[ -f "$json" ] && [ -f "$new/tools/macos/forjavi-play.sh" ] && [ ! -e "$new/.git" ] || fail archive "this is no engine"
[ "$(of version)" = "$version" ] || fail version "this engine is version $(of version), not $version"
[ "$(of wine)" = "$wine" ] || fail version "this engine is for another Wine: $(of wine)"
if [ "$wine" = arm64 ]; then w=$new/target/wine-arm64; else w=$new/target/wine-cx; fi
[ -x "$w/bin/wine" ] && [ -x "$w/bin/wineserver" ] || fail archive "this engine has no Wine"

step 4 "Adding Apple's files"
open_toolkit "$dmg"
case $kind in
    ok) ;;
    old) fail toolkit_old "$(basename "$dmg") is too old" ;;
    *) fail toolkit "$(basename "$dmg") is not Apple's Game Porting Toolkit, or cannot be opened" ;;
esac
# (For the ARM64 Wine: the rest of redist/lib is for one under Rosetta.)
if [ "$wine" = arm64 ]; then part=lib/external; else part=lib; fi
mkdir -p "$w/$part"
limited 600 ditto "$redist/$part/" "$w/$part/" || fail toolkit "Apple's files could not be copied"
# (And of its folders for Wine only the translator's two halves: whatever else is there must not take the place of Wine's own.)
if [ "$wine" = arm64 ]; then
    for part in lib/wine/aarch64-unix/libcrossarchitecture.so lib/wine/aarch64-windows/libcrossarchitecture.dll; do
        mkdir -p "$(dirname "$w/$part")"
        cp "$redist/$part" "$w/$part" || fail toolkit "Apple's files could not be copied"
    done
fi
[ -f "$w/$converter" ] || fail toolkit "Apple's files could not be copied"

step 5 "First start"
trial=${ZV_TRIAL_LIMIT:-300}
# In a Wine folder made for it, so that nothing of the player's is opened by an engine that may not work.
pfx=$work/wine-folder
server=$w/bin/wineserver
if [ "$wine" = arm64 ]; then
    # (ZV_NEW_PREFIX is for the engine's own bin/wine, which else refuses a folder that does not name the translator yet.)
    # Such a folder names Apple's translator, without which no x86-64 program starts in it (docs/macos.md).
    WINEDEBUG=-all WINEPREFIX=$pfx ZV_NEW_PREFIX=1 limited "$trial" "$w/bin/wine" wineboot --init || fail start "Wine could not make its folder"
    WINEDEBUG=-all WINEPREFIX=$pfx ZV_NEW_PREFIX=1 limited 120 "$w/bin/wine" reg add 'HKLM\Software\Microsoft\Wow64\amd64' /ve /d libcrossarchitecture.dll /f ||
        fail start "Wine's folder could not be set up"
fi
said=$work/version.txt
ran=0
FORJAVI_NO_BUILD=1 WINE=$w/bin/wine WINEPREFIX=$pfx limited "$trial" "$new/tools/macos/victory.sh" --version > "$said" || ran=$?
cat "$said"
# Its Wine has to load the Metal bridge too: without one of the bridge's files the engine starts, and the game shows no picture.
# (The program that asks opens no window.)
if [ "$wine" = arm64 ]; then bridge=$new/target/metal-arm64; else bridge=$new/target/metal-forja; fi
loads=0
if [ "$ran" = 0 ]; then
    WINEDEBUG=-all WINEPREFIX=$pfx WINEDLLPATH=$bridge limited 120 "$w/bin/wine" "$new/target/engine/bridge-check.exe" \
        "Z:$(printf %s "$bridge/x86_64-windows/victory_metal.dll" | tr / '\\')" > "$work/bridge.txt" || loads=$?
    cat "$work/bridge.txt"
fi
# Its server writes the folder's registry as it ends, and must be gone before the folder is moved.
WINEPREFIX=$pfx "$server" -k 2>/dev/null || true
WINEPREFIX=$pfx limited 60 "$server" -w || fail start "Wine did not end"
server=''
[ "$ran" = 0 ] && grep -q '^victory ' "$said" || fail start "the engine did not start on this Mac (exit $ran); the one that was here is as it was"
[ "$loads" = 0 ] && grep -q '^bridge: loaded, with its unix library' "$work/bridge.txt" || fail start "the engine's Metal bridge does not load (exit $loads): the game would show no picture; the engine that was here is as it was"
[ "$wine" = rosetta ] || grep -q 'libcrossarchitecture\.dll' "$pfx/system.reg" || fail start "Wine's folder could not be set up"

# And the script that starts the game would start it: every file is the one engine.json vouches for, the bridge among them.
if [ "$wine" = arm64 ]; then lib=$w/$converter; else lib=''; fi
FORJAVI_DRY_RUN=1 FORJAVI_WINE=$wine WINE=$w/bin/wine WINEPREFIX=$pfx FORJAVI_ARM64_PREFIX=$pfx limited 120 /usr/bin/env ${lib:+"VICTORY_MSC_LIB=$lib"} \
    /bin/sh "$new/tools/macos/forjavi-play.sh" zverdvd 'Z:\none.exe' > "$work/play.txt" 2>&1 ||
    { grep '^forjavi-play:' "$work/play.txt" || true; fail start "the engine's own script would not start it; the one that was here is as it was"; }

# It works: it takes its place, and from here on a stop has to wait. (The game may have been started since: its engine must not
# move away under it.) The Wine folder first, for an engine without one could not start; by another name until all of it is there.
trap '' TERM INT HUP
! game_runs || fail running "the game is running"
if [ ! -e "$folder" ]; then mv "$pfx" "$folder.new.$$" && mv "$folder.new.$$" "$folder" || fail folder "the Wine folder could not be put in its place"; fi
[ ! -e "$to.previous" ] || mv "$to.previous" "$work/older" || fail folder "the engine before the last could not be put aside"
[ ! -e "$to" ] || mv "$to" "$to.previous" || fail folder "the engine that is here could not be put aside"
{ [ ! -e "$to" ] && mv "$new" "$to"; } || { [ ! -e "$to.previous" ] || mv "$to.previous" "$to"; fail folder "the engine could not be put in its place"; }
# (Nobody needs the download any more.)
[ -z "$cache" ] || rm -rf "${cache:?}" || true
echo "READY $version $wine"

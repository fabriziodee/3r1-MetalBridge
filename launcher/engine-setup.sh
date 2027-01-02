#!/bin/bash
set -euo pipefail

src=$(cd -- "$(dirname -- "$0")" && pwd -P)
source "$src/driver-messages.sh"

[[ $# == 1 && -f "$1" && -r "$1" ]] ||
    fail error.toolkitInvalid 'Choose a readable Apple Game Porting Toolkit DMG.'
toolkit=$1
package="$src/engine-package.plist"
property() { /usr/bin/plutil -extract "$1" raw -o - "$package"; }
version=$(property version)
directory=$(property directory)
archive="$src/$(property archive)"
installer="$src/victory/install-engine.sh"
[[ -r "$archive" && -r "$archive.sha256" && -r "$installer" ]] ||
    fail error.engineBundleMissing 'This build is missing the 3r1 MetalBridge ARM64 engine package.'
[[ $(cut -c1-64 "$archive.sha256") == "$(property sha256)" ]] ||
    fail error.engineBundleInvalid 'The bundled engine checksum does not match the release.'
[[ $(shasum -a 256 "$installer" | cut -d ' ' -f 1) == "$(property installerSHA256)" ]] ||
    fail error.engineBundleInvalid 'The bundled installer checksum does not match the release.'

# Keep the existing application state root so launcher upgrades retain user data.
session="$HOME/Library/Application Support/3r1 MetalBridge/Engines/$directory"
mkdir -p "$session"
lock="$session/launch.lock"
/usr/bin/shlock -f "$lock" -p "$$" ||
    fail error.sessionExists 'A session is already running for this engine. Close it before trying again.'
trap 'rm -f -- "$lock"' EXIT

# Use the upstream installer in local-archive mode. It never needs a ZverDVD
# installation or a network download to add the user's Apple components.
rc=0
/usr/bin/env -i HOME="$HOME" USER="${USER:-$(id -un)}" LOGNAME="${LOGNAME:-$(id -un)}" \
    PATH="/usr/bin:/bin:/usr/sbin:/sbin" TMPDIR="${TMPDIR:-/tmp}" FORJAVI_EXE=x86_64 \
    /bin/bash "$installer" --to "$session/engine" --wine-folder "$session/prefix" \
    --version "$version" --wine arm64 --archive "$archive" --dmg "$toolkit" || rc=$?
exit "$rc"

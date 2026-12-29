#!/bin/bash
# Keep readable English on the CLI and send message IDs to the app.
message() {
    local type=$1 key=$2 text=$3 detail=${4:-}
    printf '%s\n' "$text"
    if [[ ${METALBRIDGE_UI:-0} == 1 ]]; then
        printf 'METALBRIDGE_%s\t%s' "$type" "$key"
        [[ -z "$detail" ]] || printf '\t%s' "$detail"
        printf '\n'
    fi
}
fail() { message ERROR "$@" >&2; exit 1; }
announce() { message STATUS "$@"; }

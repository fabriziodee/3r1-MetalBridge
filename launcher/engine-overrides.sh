#!/bin/bash

read_engine_overrides() {
    local entry key
    overrides=()
    [[ -n "$switches_file" ]] || return 0
    [[ -f "$switches_file" && -r "$switches_file" ]] ||
        fail error.switchesFile 'The advanced settings file is unreadable.'
    while IFS= read -r entry || [[ -n "$entry" ]]; do
        [[ "$entry" == *=* ]] || fail error.switchesFile 'Expected a name and a value.'
        key=${entry%%=*}
        if [[ "$vice_mode" == 1 ]]; then
            [[ "$key" =~ ^WINMAC_[A-Z0-9_]+$ || "$key" =~ ^(RAYS|RAYS_PLUS|WINEMSYNC|WINESYNC)$ ]] ||
                fail error.switchName 'Unsupported ViceMac parameter name.'
        else
            [[ "$key" =~ ^(VICTORY|ZV)_[A-Z0-9_]+$ && "$key" != ZV_TRANSLATE_SKIP ]] ||
                fail error.switchName 'Unsupported VIctory parameter name.'
        fi
        overrides+=("$entry")
    done < "$switches_file"
}

# The last assignment wins, as it does when the list is passed to env.
engine_value() {
    local key=$1 entry value=''
    shift
    for entry in "$@"; do
        if [[ "$entry" == "$key="* ]]; then value=${entry#*=}; fi
    done
    printf '%s' "$value"
}

show_engine_switches() {
    # This is only used by the local launcher preview, never by play or Check.
    printf '%s\n' "$@" | awk -F= 'NF { setting[$1]=$0 } END { for (key in setting) print setting[key] }' | LC_ALL=C sort
}

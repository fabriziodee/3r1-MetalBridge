#!/bin/bash
# Resolve the launch settings from the locally installed VIctory profile lists.
# Read values as data. The profile files are never evaluated as shell code.

profile_value() {
    local key=$1
    shift
    awk -v key="$key=" '
        index($0, key) == 1 { sub(/\r$/, ""); print substr($0, length(key) + 1); found=1; exit }
        END { if (!found) exit 1 }
    ' "$@" 2>/dev/null
}

append_profile_value() {
    local key=$1 value
    shift
    if value=$(profile_value "$key" "$@"); then
        graphics+=("$key=$value")
    fi
}

resolve_profile() {
    local root=$1 memory=$2 key
    local config="$root/tools/macos" recommended
    recommended="$config/zverdvd/play-now.txt"
    local main="$config/profile-zverdvd.txt" eco="$config/profile-zverdvd_eco.txt"
    local layers
    graphics=()
    profile=zverdvd
    case "$preset" in
        speed|balanced) profile=zverdvd_eco ;;
        recommended) if [[ $memory -gt 0 && $memory -le 25769803776 ]]; then profile=zverdvd_eco; fi ;;
    esac
    [[ -r "$main" ]] || fail error.mainProfile 'The engine is missing its main graphics profile.'
    layers=("$main")
    if [[ $profile == zverdvd_eco ]]; then
        [[ -r "$eco" ]] || fail error.balancedProfile 'The engine is missing the Balanced profile.'
        layers=("$eco" "$main")
    fi
    if [[ $preset == recommended ]]; then
        [[ -r "$recommended" ]] || fail error.recommendedProfile 'The engine is missing the Recommended configuration.'
        if [[ $profile == zverdvd ]]; then
            layers=("$recommended" "${layers[@]}")
            for key in VICTORY_LOD_SCALE VICTORY_TRAFFIC_DENSITY VICTORY_CROWD_DENSITY VICTORY_METAL_ALIAS_MOST; do
                append_profile_value "$key" "$recommended"
            done
        fi
        for key in VICTORY_PRESENT_SCALE VICTORY_PRESENT_FIT; do
            append_profile_value "$key" "$recommended"
        done
    fi
    output=$(profile_value VICTORY_OUTPUT "${layers[@]}" || printf '1920x1080')
    ui_size=$(profile_value VICTORY_UI_SIZE "${layers[@]}" || printf '%s' "$output")
    render=$(profile_value VICTORY_FFX_SCALE "${layers[@]}" || true)
    case "$preset" in
        speed) render=$(profile_value VICTORY_FFX_SCALE "$config/zverdvd/speed.txt" || printf '896x504') ;;
        custom)
            output=$custom_output
            ui_size=$output
            render=$custom_render
            ;;
    esac
    graphics+=("VICTORY_OUTPUT=$output" "VICTORY_UI_SIZE=$ui_size")
    [[ -z "$render" ]] || graphics+=("VICTORY_FFX_SCALE=$render")
    if [[ $framegen == on || $framegen == 2 || $framegen == 3 || $framegen == 4 || ( $framegen == auto && $preset == recommended ) ]]; then
        [[ -r "$recommended" ]] && profile_value VICTORY_FRAMEGEN "$recommended" >/dev/null ||
            fail error.framegenUnsupported 'The selected engine does not support frame generation.'
        for key in VICTORY_FRAMEGEN VICTORY_FRAMEGEN_PACE VICTORY_FRAMEGEN_READY VICTORY_FRAMEGEN_EDGE VICTORY_FRAMEGEN_RIM; do
            append_profile_value "$key" "$recommended"
        done
    fi
    case "$framegen" in
        2|3|4)
            filtered=()
            for item in "${graphics[@]}"; do
                case "$item" in
                    VICTORY_FRAMEGEN=*|VICTORY_FRAMEGEN_FACTOR=*|VICTORY_FRAMEGEN_READY=*) ;;
                    *) filtered+=("$item") ;;
                esac
            done

            graphics=("${filtered[@]}")
            graphics+=(
                "VICTORY_FRAMEGEN=mvfg"
                "VICTORY_FRAMEGEN_FACTOR=$framegen"
                "VICTORY_FRAMEGEN_READY=1"
            )
            ;;
    esac

    if [[ $dualsense == on || ( $dualsense == auto && $preset == recommended && $mouse == 0 ) ]]; then
        graphics+=(VICTORY_DUALSENSE=1 VICTORY_DS_TRIGGERS=1 VICTORY_DS_RUMBLE=1 VICTORY_DS_HAPTICS=1)
    fi
    if [[ $variant == diagnostics ]]; then
        graphics+=(VICTORY_METAL_CPU_TIMES=1 VICTORY_METAL_GPU_TIMES=1 VICTORY_METAL_QUEUE_STATS=1)
    fi
    # P07.9.8: Eco Speed performance defaults.
    # Explicit user overrides retain precedence.
    if [[ $preset == speed && $mouse == direct ]]; then
        graphics+=(
            VICTORY_COPY_BACK_SPANS=0
            VICTORY_HEAP_SYNC_PAR_MIN=2048
            VICTORY_HEAP_SYNC_SCRATCH=1
            VICTORY_HEAP_SYNC_SMALL=1
            VICTORY_METAL_ARGS_REUSE=1
            VICTORY_METAL_ASYNC_RESIDENCY=1
            VICTORY_METAL_COMPLETION_EARLY=1
            VICTORY_METAL_HOLD_HEAP=1
            VICTORY_METAL_HOLD_RELEASE=1
            VICTORY_METAL_MERGE_PASSES=1
            VICTORY_METAL_MESH_PULL_SORT=1
            VICTORY_METAL_PRESENT_ONE_PASS=1
            VICTORY_METAL_PULL_MERGE=1
            VICTORY_METAL_RELEASE_BATCH=1
            VICTORY_METAL_RESIDENCY_BATCH=1
            VICTORY_METAL_SHARED_PSO=0
            VICTORY_METAL_SUBMIT_AHEAD=1
        )
    fi
    [[ $hdr != on ]] || graphics+=(VICTORY_HDR=1)
}

show_profile() {
    local displayed_render=$render
    if [[ "$render" != *x* ]]; then
        displayed_render=$(awk -v size="$output" -v scale="$render" 'BEGIN {
            split(size, side, "x"); if (scale == "") scale=2/3;
            printf "%dx%d", int(side[1]*scale+0.001), int(side[2]*scale+0.001);
        }')
    fi
    printf '%s\t%s\t%s\n' "$output" "$displayed_render" "$profile"
}

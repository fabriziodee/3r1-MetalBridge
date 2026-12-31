#!/bin/bash

validate_vice_options() {
    local amount
    case "$vice_output" in ""|1280x720|1664x936|1920x1080|2560x1440|3840x2160) ;; *) fail error.resolution 'Unsupported output resolution.' ;; esac
    case "$vice_scale" in ""|44|45|50|52|58|66) ;; *) fail error.scale 'Unsupported internal resolution scale.' ;; esac
    case "$vice_upscaler" in auto|metalfx|fsr4) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    case "$vice_fg" in auto|off|2|3) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    case "$vice_aniso" in ""|0|2|4|8|16) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    case "$vice_mips" in ""|0|1|2|3) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    case "$vice_drawable" in preset|output) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    case "$vice_keymap" in ""|pc|xbox|playstation) ;; *) fail error.input 'Unsupported control layout.' ;; esac
    for amount in "$vice_crowd" "$vice_traffic" "$vice_draw"; do
        case "$amount" in ""|0.20|0.30|0.40|0.50|0.60|0.75|1.00) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    done
    for amount in "$vice_aim" "$vice_counter"; do
        case "$amount" in 0|1) ;; *) fail error.graphics 'Invalid graphics option.' ;; esac
    done
}

vice_value() {
    local name=$1 entry
    for entry in "${vice_graphics[@]}"; do
        if [[ "$entry" == "$name="* ]]; then
            printf '%s\n' "${entry#*=}"
            return
        fi
    done
    return 1
}

vice_set() {
    local name=$1 value=$2 index
    for index in "${!vice_graphics[@]}"; do
        if [[ "${vice_graphics[index]}" == "$name="* ]]; then
            vice_graphics[index]="$name=$value"
            return
        fi
    done
    vice_graphics+=("$name=$value")
}

vice_override() {
    if [[ -n "$2" ]]; then vice_set "$1" "$2"; fi
}

resolve_vice_profile() {
    local root=$1 entry name scale asset_dir fg drawable exact effective mode custom_scale custom_mode
    local config="$src/m1-max-quality.txt"
    [[ -r "$config" ]] || fail error.scriptMissing 'The included ViceMac preset is missing.'
    vice_graphics=()
    while IFS= read -r entry || [[ -n "$entry" ]]; do
        case "$entry" in ''|'#'*) continue ;; esac
        [[ "$entry" =~ ^WINMAC_[A-Z0-9_]+= ]] || fail error.scriptMissing 'The included ViceMac preset is invalid.'
        vice_graphics+=("$entry")
    done < "$config"

    case "$preset" in
        vicemac-standard)
            vice_set WINMAC_OUTPUT 1920x1080
            vice_set WINMAC_UPSCALER_MODE 50%
            vice_set WINMAC_METALFX_FG_FACTOR 2
            vice_set WINMAC_CROWD_DENSITY 0.60
            vice_set WINMAC_TRAFFIC_DENSITY 0.60
            ;;
        m1-max-performance|m1-max-native)
            vice_set WINMAC_UPSCALER_MODE 45%
            vice_set WINMAC_GRAPHICS_PRESET ultralow
            vice_set WINMAC_AMBIENT 1
            vice_set WINMAC_WIRE_OVERLAY 0
            vice_set WINMAC_METALFX_TEMPORAL_CLAMP 0
            vice_set WINMAC_CROWD_DENSITY 0.20
            vice_set WINMAC_TRAFFIC_DENSITY 0.20
            vice_set WINMAC_DRAW_SCALE 0.20
            if [[ "$preset" == m1-max-native ]]; then
                vice_set WINMAC_METAL_ANISOTROPY 0
                vice_set WINMAC_METALFX_FG 0
            fi
            ;;
        m1-max-detail)
            vice_set WINMAC_OUTPUT 1664x936
            vice_set WINMAC_UPSCALER_MODE 44%
            ;;
    esac

    vice_override WINMAC_OUTPUT "$vice_output"
    vice_override WINMAC_UPSCALER_MODE "${vice_scale:+$vice_scale%}"
    vice_override WINMAC_METAL_ANISOTROPY "$vice_aniso"
    vice_override WINMAC_CROWD_DENSITY "$vice_crowd"
    vice_override WINMAC_TRAFFIC_DENSITY "$vice_traffic"
    vice_override WINMAC_DRAW_SCALE "$vice_draw"
    vice_override WINMAC_METAL_TEX_MIP_DROP "$vice_mips"
    vice_override WINMAC_KEYMAP "$vice_keymap"
    vice_set WINMAC_AIM_TOGGLE "$vice_aim"
    vice_set WINMAC_METAL_FPS_OVERLAY "$vice_counter"
    vice_set WINMAC_SETTINGS_MENU 1
    if [[ "$hdr" == on ]]; then vice_set WINMAC_HDR 1; fi
    if [[ "$prewarm" == 1 ]]; then vice_set WINMAC_PREWARM 1; fi
    if [[ "$variant" == diagnostics ]]; then
        vice_set WINMAC_METAL_STATS 1
        vice_set WINMAC_METAL_CPU_TIMES 1
    fi

    for entry in "${overrides[@]+"${overrides[@]}"}"; do
        case "$entry" in
            WINMAC_OUTPUT=*|WINMAC_UPSCALER_MODE=*) vice_set "${entry%%=*}" "${entry#*=}" ;;
        esac
    done
    output=$(vice_value WINMAC_OUTPUT)
    scale=$(vice_value WINMAC_UPSCALER_MODE)
    case "$output" in
        2560x1440|3840x2160)
            vice_set WINMAC_CONSOLE series-x
            vice_set WINMAC_PRESENT_MAX "$output"
            ;;
    esac
    drawable=$output
    if [[ "$output" == 1280x720 && "$vice_drawable" != output ]]; then drawable=1272x686; fi
    vice_set WINMAC_METAL_DRAWABLE "$drawable"

    if [[ "$output" == 1920x1080 &&
          ( "$vice_upscaler" == fsr4 || ( "$vice_upscaler" == auto && "$preset" == vicemac-standard ) ) ]]; then
        asset_dir=$(cat "$root/target/metal-fsr4/fsr4-root" 2>/dev/null || true)
        if [[ -n "$asset_dir" && -r "$asset_dir/src/fsr41x/fsr41x_reduced_grid.h" &&
              -s "$root/target/metal-fsr4/x86_64-windows/winmac_metal.dll" &&
              -s "$root/target/metal-fsr4/x86_64-unix/winmac_metal.so" ]]; then
            vice_set WINMAC_FSR4 1
            vice_set WINMAC_FSR4_MODE lite-rg
        fi
    fi

    fg=$(vice_value WINMAC_METALFX_FG_FACTOR)
    if [[ "$(vice_value WINMAC_METALFX_FG)" == 0 ]]; then fg=off; fi
    if [[ "$vice_fg" != auto ]]; then fg=$vice_fg; fi
    if [[ "$fg" == off ]]; then
        vice_set WINMAC_METALFX_FG 0
        vice_set WINMAC_FRAME_RATE 60
    else
        vice_set WINMAC_METALFX_FG 1
        vice_set WINMAC_METALFX_FG_FACTOR "$fg"
    fi

    for entry in "${overrides[@]+"${overrides[@]}"}"; do
        name=${entry%%=*}
        vice_set "$name" "${entry#*=}"
    done
    exact=$(vice_value WINMAC_RENDER_SIZE || true)
    custom_scale=$(vice_value WINMAC_RENDER_SCALE || true)
    custom_mode=$(engine_value WINMAC_UPSCALER_MODE "${overrides[@]+"${overrides[@]}"}")
    if [[ -z "$custom_mode" && ( -n "$exact" || -n "$custom_scale" ) ]]; then
        # A preset percentage installs a different sizing hook and masks raw scale.
        vice_set WINMAC_UPSCALER_MODE quality
        scale=quality
    fi
    effective_fg=off
    if [[ "$(vice_value WINMAC_METALFX_FG)" != 0 ]]; then
        effective_fg=$(vice_value WINMAC_METALFX_FG_FACTOR)
    fi
    case "$(vice_value WINMAC_FSR4)" in
        1|412)
            mode=$(vice_value WINMAC_FSR4_MODE || true)
            effective_upscaler="fsr4-${mode:-lite}"
            ;;
        *)
            effective=$(vice_value WINMAC_FIDELITYFX_METALFX)
            case "$effective" in
                temporal) effective_upscaler=metalfx ;;
                spatial|bilinear) effective_upscaler=$effective ;;
                *) effective_upscaler=game ;;
            esac
            ;;
    esac

    if [[ "$exact" =~ ^[0-9]+x[0-9]+$ ]]; then
        render=$exact
    elif [[ "$custom_scale" =~ ^[0-9]+([.][0-9]+)?$ && "$output" =~ ^[0-9]+x[0-9]+$ ]]; then
        render=$(awk -v size="$output" -v scale="$custom_scale" 'BEGIN {
            split(size, side, "x")
            printf "%dx%d", int(side[1] * scale / 16 + 0.5) * 16, int(side[2] * scale / 16 + 0.5) * 16
        }')
    elif [[ "$output" == 3840x2160 && "$scale" == 50% ]]; then
        # This combination used the engine's stock 1920 × 1080 render grid on the M1 Max.
        render=1920x1080
    elif [[ "$output" =~ ^[0-9]+x[0-9]+$ && "$scale" =~ ^[0-9]+%$ ]]; then
        render=$(awk -v size="$output" -v scale="$scale" 'BEGIN {
            split(size, side, "x"); sub(/%$/, "", scale)
            width = int((side[1] * scale + 800) / 1600) * 16
            height = int((side[2] * scale + 800) / 1600) * 16
            if (height % 64 == 0) height += side[2] * scale >= height * 100 ? 16 : -16
            printf "%dx%d", width, height
        }')
    else render=auto; fi
    if [[ ! "$output" =~ ^[0-9]+x[0-9]+$ ]]; then output=auto; fi
    profile=$preset
}

show_vice_profile() {
    printf '%s\t%s\t%s\t%s\t%s\n' "$output" "$render" "$profile" "$effective_upscaler" "$effective_fg"
}

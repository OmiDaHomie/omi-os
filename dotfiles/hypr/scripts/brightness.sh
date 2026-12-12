#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Safe Screen Brightness Helper (brightness.sh)
# Never touches keyboard/NIC LEDs (e.g. input*::capslock).
#
# Usage:
#   brightness.sh get
#   brightness.sh set <pct>
#   brightness.sh up [step]
#   brightness.sh down [step]
#
# Backend priority:
#   1. Real kernel backlight device (/sys/class/backlight/*) via brightnessctl -c backlight
#   2. hyprsunset software gamma (instant, multi-monitor, no sudo/i2c needed)
#   3. ddcutil (if installed and /dev/i2c-* accessible without sudo)
# ==============================================================================
set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}"
CACHE_FILE="$CACHE_DIR/omi-brightness"
MIN_PCT=10
MAX_PCT=100

mkdir -p "$CACHE_DIR"

clamp() {
    local val="${1:-100}"
    # Strip decimals / non-numeric suffix safely
    val=$(awk -v v="$val" 'BEGIN { printf "%d", v + 0.5 }' 2>/dev/null || echo 100)
    if (( val < MIN_PCT )); then val=$MIN_PCT; fi
    if (( val > MAX_PCT )); then val=$MAX_PCT; fi
    printf '%d' "$val"
}

save_cache() {
    printf '%d\n' "$1" > "$CACHE_FILE"
}

read_cache() {
    if [[ -r "$CACHE_FILE" ]]; then
        local cached
        cached=$(tr -dc '0-9' < "$CACHE_FILE" || true)
        if [[ -n "$cached" ]]; then
            clamp "$cached"
            return 0
        fi
    fi
    printf '100'
}

has_backlight() {
    local d
    for d in /sys/class/backlight/*; do
        [[ -e "$d" ]] && return 0
    done
    return 1
}

ensure_hyprsunset() {
    command -v hyprsunset >/dev/null 2>&1 || return 1
    if hyprctl hyprsunset gamma >/dev/null 2>&1; then
        return 0
    fi
    if ! pgrep -x hyprsunset >/dev/null 2>&1; then
        setsid -f hyprsunset --identity </dev/null >/dev/null 2>&1 || true
    fi
    local i
    for i in 1 2 3 4 5 6 7 8 9 10; do
        if hyprctl hyprsunset gamma >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.1
    done
    return 1
}

has_ddcutil() {
    command -v ddcutil >/dev/null 2>&1 || return 1
    local dev
    for dev in /dev/i2c-*; do
        [[ -r "$dev" && -w "$dev" ]] && return 0
    done
    return 1
}

get_brightness() {
    local pct=""
    if has_backlight && command -v brightnessctl >/dev/null 2>&1; then
        pct=$(brightnessctl -c backlight -m 2>/dev/null | awk -F, 'NR==1 { gsub(/%/, "", $4); print $4 }' || true)
    elif ensure_hyprsunset; then
        pct=$(hyprctl hyprsunset gamma 2>/dev/null | head -n1 | tr -d '[:space:]' || true)
    fi

    if [[ -z "$pct" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
        pct=$(read_cache)
    else
        pct=$(clamp "$pct")
    fi

    save_cache "$pct"
    printf '%d\n' "$pct"
}

set_brightness() {
    local target
    target=$(clamp "${1:-100}")

    if has_backlight && command -v brightnessctl >/dev/null 2>&1; then
        brightnessctl -c backlight set "${target}%" >/dev/null 2>&1
    elif ensure_hyprsunset; then
        hyprctl hyprsunset gamma "$target" >/dev/null 2>&1
    elif has_ddcutil; then
        ddcutil setvcp 10 "$target" >/dev/null 2>&1 || true
    fi

    save_cache "$target"
    printf '%d\n' "$target"
}

cmd="${1:-get}"
case "$cmd" in
    get)
        get_brightness
        ;;
    set)
        set_brightness "${2:-100}"
        ;;
    up)
        step="${2:-5}"
        cur=$(get_brightness)
        set_brightness "$(( cur + step ))"
        ;;
    down)
        step="${2:-5}"
        cur=$(get_brightness)
        set_brightness "$(( cur - step ))"
        ;;
    *)
        echo "Usage: $0 {get|set <pct>|up [step]|down [step]}" >&2
        exit 1
        ;;
esac

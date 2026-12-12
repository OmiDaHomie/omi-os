#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Smart Window Snap (Super + Shift + Arrow Keys)
# ==============================================================================
set -euo pipefail

DIR="${1:-left}"

if ! command -v jq >/dev/null 2>&1; then
    exec hyprctl dispatch "hl.dsp.window.move({ direction = '${DIR}' })"
fi

WIN_JSON="$(hyprctl -j activewindow 2>/dev/null || echo '{}')"
IS_FLOATING="$(printf '%s' "$WIN_JSON" | jq -r '.floating // false')"

if [[ "$IS_FLOATING" == "true" ]]; then
    MON_JSON="$(hyprctl -j monitors | jq '.[] | select(.focused == true)')"
    MW="$(printf '%s' "$MON_JSON" | jq -r '(.width / .scale) | floor')"
    MH="$(printf '%s' "$MON_JSON" | jq -r '(.height / .scale) | floor')"
    MX="$(printf '%s' "$MON_JSON" | jq -r '.x')"
    MY="$(printf '%s' "$MON_JSON" | jq -r '.y')"

    TOP_PAD=56
    BOT_PAD=80
    GAP=14
    USABLE_W=$(( MW - GAP * 2 ))
    USABLE_H=$(( MH - TOP_PAD - BOT_PAD ))
    HALF_W=$(( (USABLE_W - GAP) / 2 ))

    case "$DIR" in
        left)
            hyprctl eval "hl.dispatch(hl.dsp.window.resize({ exact = true, x = ${HALF_W}, y = ${USABLE_H} })); hl.dispatch(hl.dsp.window.move({ exact = true, x = $((MX + GAP)), y = $((MY + TOP_PAD)) }))"
            ;;
        right)
            hyprctl eval "hl.dispatch(hl.dsp.window.resize({ exact = true, x = ${HALF_W}, y = ${USABLE_H} })); hl.dispatch(hl.dsp.window.move({ exact = true, x = $((MX + GAP + HALF_W + GAP)), y = $((MY + TOP_PAD)) }))"
            ;;
        up)
            hyprctl eval "hl.dispatch(hl.dsp.window.resize({ exact = true, x = ${USABLE_W}, y = ${USABLE_H} })); hl.dispatch(hl.dsp.window.move({ exact = true, x = $((MX + GAP)), y = $((MY + TOP_PAD)) }))"
            ;;
        down)
            CENTER_W=$(( USABLE_W * 65 / 100 ))
            CENTER_H=$(( USABLE_H * 72 / 100 ))
            hyprctl eval "hl.dispatch(hl.dsp.window.resize({ exact = true, x = ${CENTER_W}, y = ${CENTER_H} })); hl.dispatch(hl.dsp.window.center())"
            ;;
    esac
else
    hyprctl dispatch "hl.dsp.window.move({ direction = '${DIR}' })"
fi

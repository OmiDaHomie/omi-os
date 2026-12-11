#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Smart Window Snap (Super + Shift + Arrow Keys)
# - If active window is FLOATING: snaps cleanly to screen Left / Right / Top
#   (maximize) / Bottom (restore centered), just like Windows 11 / macOS!
# - If active window is TILED: moves the tiled window in that direction.
# ==============================================================================
set -euo pipefail

DIR="${1:-left}"

if ! command -v jq >/dev/null 2>&1; then
    case "$DIR" in
        left)  exec hyprctl dispatch movewindow l ;;
        right) exec hyprctl dispatch movewindow r ;;
        up)    exec hyprctl dispatch movewindow u ;;
        down)  exec hyprctl dispatch movewindow d ;;
    esac
fi

WIN_JSON="$(hyprctl -j activewindow 2>/dev/null || echo '{}')"
IS_FLOATING="$(printf '%s' "$WIN_JSON" | jq -r '.floating // false')"

if [[ "$IS_FLOATING" == "true" ]]; then
    MON_JSON="$(hyprctl -j monitors | jq '.[] | select(.focused == true)')"
    MW="$(printf '%s' "$MON_JSON" | jq -r '(.width / .scale) | floor')"
    MH="$(printf '%s' "$MON_JSON" | jq -r '(.height / .scale) | floor')"
    MX="$(printf '%s' "$MON_JSON" | jq -r '.x')"
    MY="$(printf '%s' "$MON_JSON" | jq -r '.y')"

    # Reserve comfortable margins for TopBar (52px) and Bottom Dock (76px)
    TOP_PAD=56
    BOT_PAD=80
    GAP=14
    USABLE_W=$(( MW - GAP * 2 ))
    USABLE_H=$(( MH - TOP_PAD - BOT_PAD ))
    HALF_W=$(( (USABLE_W - GAP) / 2 ))

    case "$DIR" in
        left)
            hyprctl --batch "dispatch resizeactive exact ${HALF_W} ${USABLE_H}; dispatch moveactive exact $((MX + GAP)) $((MY + TOP_PAD))"
            ;;
        right)
            hyprctl --batch "dispatch resizeactive exact ${HALF_W} ${USABLE_H}; dispatch moveactive exact $((MX + GAP + HALF_W + GAP)) $((MY + TOP_PAD))"
            ;;
        up)
            hyprctl --batch "dispatch resizeactive exact ${USABLE_W} ${USABLE_H}; dispatch moveactive exact $((MX + GAP)) $((MY + TOP_PAD))"
            ;;
        down)
            CENTER_W=$(( USABLE_W * 65 / 100 ))
            CENTER_H=$(( USABLE_H * 72 / 100 ))
            hyprctl --batch "dispatch resizeactive exact ${CENTER_W} ${CENTER_H}; dispatch centerwindow"
            ;;
    esac
else
    case "$DIR" in
        left)  hyprctl dispatch movewindow l ;;
        right) hyprctl dispatch movewindow r ;;
        up)    hyprctl dispatch movewindow u ;;
        down)  hyprctl dispatch movewindow d ;;
    esac
fi

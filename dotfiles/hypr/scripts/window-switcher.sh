#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Classic Visual Alt+Tab Window Switcher
# Prefers hyprswitch GUI if running, falls back to styled Rofi window switcher,
# and finally native Hyprland cyclenext so Alt+Tab never fails.
# ==============================================================================
set -euo pipefail

DIRECTION="${1:-next}"

if command -v hyprswitch >/dev/null 2>&1 && pgrep -x hyprswitch >/dev/null 2>&1; then
    if [[ "$DIRECTION" == "prev" ]]; then
        exec hyprswitch gui --mod-key alt --key tab --close mod-key-release --reverse-key=mod=shift --reverse
    else
        exec hyprswitch gui --mod-key alt --key tab --close mod-key-release --reverse-key=mod=shift
    fi
elif command -v rofi >/dev/null 2>&1; then
    exec rofi -show window -theme "$HOME/.config/rofi/window-switcher.rasi"
else
    if [[ "$DIRECTION" == "prev" ]]; then
        exec hyprctl dispatch cyclenext prev
    else
        exec hyprctl dispatch cyclenext
    fi
fi

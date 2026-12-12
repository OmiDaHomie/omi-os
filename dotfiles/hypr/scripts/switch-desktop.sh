#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Synchronized Multi-Monitor Virtual Desktop Switcher (Hyprland 0.57+)
# ==============================================================================
# Maps Desktop d (1..9) across all connected enabled monitors sorted by id:
#   Monitor index m (0, 1, 2, ...) -> workspace (m * 10 + d)
#     Monitor 0: workspaces 1..9
#     Monitor 1: workspaces 11..19
#     Monitor 2: workspaces 21..29
#
# Usage:
#   switch-desktop.sh switch <1..9>
#   switch-desktop.sh <1..9>
#   switch-desktop.sh next
#   switch-desktop.sh prev
#   switch-desktop.sh move <1..9>
#   switch-desktop.sh sync-rules
# ==============================================================================
set -euo pipefail

ACTION="${1:-switch}"
ARG="${2:-1}"

if [[ "$ACTION" =~ ^[1-9]$ ]]; then
    ARG="$ACTION"
    ACTION="switch"
fi

clamp_desktop() {
    local d="${1:-1}"
    if ! [[ "$d" =~ ^[0-9]+$ ]]; then
        echo 1
        return
    fi
    if (( d < 1 )); then d=1; fi
    if (( d > 9 )); then d=9; fi
    echo "$d"
}

# Fast path: call the in-process Lua omi_desktop module defined in hyprland.lua
run_lua_if_available() {
    local expr="$1"
    hyprctl eval "if type(omi_desktop) == 'table' then ${expr} end" >/dev/null 2>&1
}

case "$ACTION" in
    switch)
        D="$(clamp_desktop "$ARG")"
        run_lua_if_available "omi_desktop.switch(${D})"
        ;;
    next)
        run_lua_if_available "omi_desktop.step(1)"
        ;;
    prev)
        run_lua_if_available "omi_desktop.step(-1)"
        ;;
    move)
        D="$(clamp_desktop "$ARG")"
        run_lua_if_available "omi_desktop.move(${D})"
        ;;
    sync-rules)
        run_lua_if_available "omi_desktop.sync_rules()"
        ;;
    *)
        echo "Usage: $0 {switch <1..9>|next|prev|move <1..9>|sync-rules}" >&2
        exit 1
        ;;
esac

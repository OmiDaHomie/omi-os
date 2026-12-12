#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Window Minimize / Restore / Show Desktop (Hyprland 0.57+ Lua IPC)
# ==============================================================================
set -euo pipefail

ACTION="${1:-minimize}"
TARGET_ADDR="${2:-}"

CUR_WS="$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // 1')"

case "$ACTION" in
    minimize)
        WIN_ADDR="$(hyprctl -j activewindow 2>/dev/null | jq -r '.address // empty')"
        if [[ -n "$WIN_ADDR" && "$WIN_ADDR" != "null" ]]; then
            hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:minimized', silent = true, window = 'address:${WIN_ADDR}' })"
        fi
        ;;

    restore)
        if [[ -n "$TARGET_ADDR" ]]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.move({ workspace = ${CUR_WS}, window = 'address:${TARGET_ADDR}' })); hl.dispatch(hl.dsp.focus({ window = 'address:${TARGET_ADDR}' }))"
        fi
        ;;

    restore-last)
        LAST_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r '.[] | select(.workspace.name == "special:minimized") | .address' | tail -n1)"
        if [[ -n "$LAST_ADDR" && "$LAST_ADDR" != "null" ]]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.move({ workspace = ${CUR_WS}, window = 'address:${LAST_ADDR}' })); hl.dispatch(hl.dsp.focus({ window = 'address:${LAST_ADDR}' }))"
        fi
        ;;

    toggle-app)
        CLASS_REGEX="${2:-}"
        LAUNCH_CMD="${3:-}"

        MIN_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r --arg re "$CLASS_REGEX" '.[] | select((.class | test($re; "i")) and .workspace.name == "special:minimized") | .address' | head -n1)"
        if [[ -n "$MIN_ADDR" && "$MIN_ADDR" != "null" ]]; then
            hyprctl eval "hl.dispatch(hl.dsp.window.move({ workspace = ${CUR_WS}, window = 'address:${MIN_ADDR}' })); hl.dispatch(hl.dsp.focus({ window = 'address:${MIN_ADDR}' }))"
            exit 0
        fi

        ACTIVE_ADDR="$(hyprctl -j activewindow 2>/dev/null | jq -r '.address // empty')"
        OPEN_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r --arg re "$CLASS_REGEX" '.[] | select((.class | test($re; "i")) and (.workspace.name | startswith("special:") | not)) | .address' | head -n1)"

        if [[ -n "$OPEN_ADDR" && "$OPEN_ADDR" != "null" ]]; then
            if [[ "$OPEN_ADDR" == "$ACTIVE_ADDR" ]]; then
                hyprctl dispatch "hl.dsp.window.move({ workspace = 'special:minimized', silent = true, window = 'address:${ACTIVE_ADDR}' })"
            else
                hyprctl dispatch "hl.dsp.focus({ window = 'address:${OPEN_ADDR}' })"
            fi
        elif [[ -n "$LAUNCH_CMD" ]]; then
            nohup sh -c "$LAUNCH_CMD" >/dev/null 2>&1 &
        fi
        ;;

    show-desktop)
        PEEK_ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r '.[] | select(.workspace.name == "special:desktop_peek") | .address')"
        if [[ -n "$PEEK_ADDRS" ]]; then
            LUA=""
            while IFS= read -r addr; do
                [[ -z "$addr" ]] && continue
                LUA+="hl.dispatch(hl.dsp.window.move({ workspace = ${CUR_WS}, silent = true, window = 'address:${addr}' })); "
            done <<< "$PEEK_ADDRS"
            [[ -n "$LUA" ]] && hyprctl eval "$LUA"
        else
            VISIBLE_ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r --argjson ws "$CUR_WS" '.[] | select(.workspace.id == $ws) | .address')"
            LUA=""
            while IFS= read -r addr; do
                [[ -z "$addr" ]] && continue
                LUA+="hl.dispatch(hl.dsp.window.move({ workspace = 'special:desktop_peek', silent = true, window = 'address:${addr}' })); "
            done <<< "$VISIBLE_ADDRS"
            [[ -n "$LUA" ]] && hyprctl eval "$LUA"
        fi
        ;;
esac

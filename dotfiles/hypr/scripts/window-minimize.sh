#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Windows-Style Minimize-to-Dock & Win+D Show Desktop Manager
# Uses Hyprland special workspaces (`special:minimized` and `special:desktop_peek`)
# so windows minimize into the Dock and restore with a single click!
# ==============================================================================
set -euo pipefail

ACTION="${1:-minimize}"
TARGET_ADDR="${2:-}"

CUR_WS="$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // 1')"

case "$ACTION" in
    minimize)
        WIN_ADDR="$(hyprctl -j activewindow 2>/dev/null | jq -r '.address // empty')"
        if [[ -n "$WIN_ADDR" && "$WIN_ADDR" != "null" ]]; then
            hyprctl dispatch movetoworkspacesilent "special:minimized,address:${WIN_ADDR}"
        fi
        ;;

    restore)
        if [[ -n "$TARGET_ADDR" ]]; then
            hyprctl --batch "dispatch movetoworkspace ${CUR_WS},address:${TARGET_ADDR}; dispatch focuswindow address:${TARGET_ADDR}"
        fi
        ;;

    restore-last)
        LAST_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r '.[] | select(.workspace.name == "special:minimized") | .address' | tail -n1)"
        if [[ -n "$LAST_ADDR" && "$LAST_ADDR" != "null" ]]; then
            hyprctl --batch "dispatch movetoworkspace ${CUR_WS},address:${LAST_ADDR}; dispatch focuswindow address:${LAST_ADDR}"
        fi
        ;;

    toggle-app)
        # Windows Taskbar click behavior:
        # 1) If app has a minimized window -> restore & focus it
        # 2) If app is currently focused -> minimize it to dock
        # 3) If app is open but unfocused -> focus it
        # 4) If app is not running -> launch it
        CLASS_REGEX="${2:-}"
        LAUNCH_CMD="${3:-}"

        MIN_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r --arg re "$CLASS_REGEX" '.[] | select((.class | test($re; "i")) and .workspace.name == "special:minimized") | .address' | head -n1)"
        if [[ -n "$MIN_ADDR" && "$MIN_ADDR" != "null" ]]; then
            hyprctl --batch "dispatch movetoworkspace ${CUR_WS},address:${MIN_ADDR}; dispatch focuswindow address:${MIN_ADDR}"
            exit 0
        fi

        ACTIVE_ADDR="$(hyprctl -j activewindow 2>/dev/null | jq -r '.address // empty')"
        ACTIVE_CLASS="$(hyprctl -j activewindow 2>/dev/null | jq -r '.class // empty')"

        OPEN_ADDR="$(hyprctl -j clients 2>/dev/null | jq -r --arg re "$CLASS_REGEX" '.[] | select((.class | test($re; "i")) and (.workspace.name | startswith("special:") | not)) | .address' | head -n1)"

        if [[ -n "$OPEN_ADDR" && "$OPEN_ADDR" != "null" ]]; then
            if [[ "$OPEN_ADDR" == "$ACTIVE_ADDR" ]]; then
                hyprctl dispatch movetoworkspacesilent "special:minimized,address:${ACTIVE_ADDR}"
            else
                hyprctl dispatch focuswindow "address:${OPEN_ADDR}"
            fi
        elif [[ -n "$LAUNCH_CMD" ]]; then
            nohup sh -c "$LAUNCH_CMD" >/dev/null 2>&1 &
        fi
        ;;

    show-desktop)
        # Win + D toggle: if windows are parked in special:desktop_peek, restore all;
        # otherwise park all windows on the current workspace to reveal the clean desktop.
        PEEK_ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r '.[] | select(.workspace.name == "special:desktop_peek") | .address')"
        if [[ -n "$PEEK_ADDRS" ]]; then
            BATCH=""
            while IFS= read -r addr; do
                [[ -z "$addr" ]] && continue
                BATCH+="dispatch movetoworkspacesilent ${CUR_WS},address:${addr}; "
            done <<< "$PEEK_ADDRS"
            [[ -n "$BATCH" ]] && hyprctl --batch "$BATCH"
        else
            VISIBLE_ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r --argjson ws "$CUR_WS" '.[] | select(.workspace.id == $ws) | .address')"
            BATCH=""
            while IFS= read -r addr; do
                [[ -z "$addr" ]] && continue
                BATCH+="dispatch movetoworkspacesilent special:desktop_peek,address:${addr}; "
            done <<< "$VISIBLE_ADDRS"
            [[ -n "$BATCH" ]] && hyprctl --batch "$BATCH"
        fi
        ;;
esac

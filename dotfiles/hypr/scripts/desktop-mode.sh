#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Persistent 1-Click Desktop Layout Mode Switcher (desktop-mode.sh)
# Persists mode in ~/.config/hypr/mode.lua so reboots/reloads keep user choice,
# and preserves floating dialogs/PiP/calculators when switching to tiling.
# ==============================================================================
set -euo pipefail

HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
STATE_FILE="$HYPR_DIR/.desktop-mode"
MODE_LUA="$HYPR_DIR/mode.lua"

CURRENT="floating"
[[ -f "$STATE_FILE" ]] && CURRENT="$(tr -d '[:space:]' < "$STATE_FILE")"

REQ="${1:-toggle}"
if [[ "$REQ" == "toggle" ]]; then
    NEXT=$([[ "$CURRENT" == "floating" ]] && echo "tiling" || echo "floating")
else
    NEXT="$REQ"
fi

mkdir -p "$HYPR_DIR"
printf '%s\n' "$NEXT" > "$STATE_FILE"
CUR_WS="$(hyprctl -j activeworkspace 2>/dev/null | jq -r '.id // 1')"

if [[ "$NEXT" == "floating" ]]; then
    cat << 'EOF' > "$MODE_LUA"
-- Managed by desktop-mode.sh: Hybrid Floating Mode
hl.window_rule({
    name   = "omi-mode-float",
    match  = { class = ".*" },
    float  = true,
    center = true,
})
EOF
    hyprctl reload >/dev/null 2>&1 || true

    ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r --argjson ws "$CUR_WS" '.[] | select(.workspace.id == $ws and .floating == false) | .address')"
    while IFS= read -r addr; do
        [[ -z "$addr" ]] && continue
        hyprctl eval "hl.dispatch(hl.dsp.focus({ window = 'address:${addr}' })); hl.dispatch(hl.dsp.window.float({ action = 'enable', window = 'address:${addr}' })); hl.dispatch(hl.dsp.window.resize({ exact = true, x = 980, y = 640 })); hl.dispatch(hl.dsp.window.center())" >/dev/null 2>&1 || true
    done <<< "$ADDRS"
else
    cat << 'EOF' > "$MODE_LUA"
-- Managed by desktop-mode.sh: Hyprland Auto-Tiling Mode
EOF
    hyprctl reload >/dev/null 2>&1 || true

    # Only tile normal windows — skip pinned PiP, modals, and floating utility classes
    ADDRS="$(hyprctl -j clients 2>/dev/null | jq -r --argjson ws "$CUR_WS" '
        .[] | select(
            .workspace.id == $ws
            and .floating == true
            and (.pinned | not)
            and ((.class // "") | test("pavucontrol|blueman|nm-connection|Calculator|galculator|qalculate|polkit|nwg-look"; "i") | not)
            and ((.title // "") | test("Picture-in-Picture|Picture in picture"; "i") | not)
        ) | .address
    ')"
    while IFS= read -r addr; do
        [[ -z "$addr" ]] && continue
        hyprctl dispatch "hl.dsp.window.float({ action = 'disable', window = 'address:${addr}' })" >/dev/null 2>&1 || true
    done <<< "$ADDRS"
fi

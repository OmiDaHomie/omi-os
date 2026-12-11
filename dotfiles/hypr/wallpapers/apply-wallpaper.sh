#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Wallpaper Manager (Controlled via ControlCenter.qml or CLI)
# Supports swww (animated transitions), swaybg, or hyprctl fallback.
# ==============================================================================
set -euo pipefail

PRESET="${1:-obsidian-waves}"
WALL_DIR="$HOME/.config/hypr/wallpapers"
STATE_FILE="$WALL_DIR/.current"

mkdir -p "$WALL_DIR"

if [[ -f "$PRESET" ]]; then
    TARGET="$PRESET"
elif [[ -f "$WALL_DIR/${PRESET}.jpg" ]]; then
    TARGET="$WALL_DIR/${PRESET}.jpg"
elif [[ -f "$WALL_DIR/${PRESET}.png" ]]; then
    TARGET="$WALL_DIR/${PRESET}.png"
elif [[ -f "$WALL_DIR/${PRESET}.svg" ]]; then
    TARGET="$WALL_DIR/${PRESET}.svg"
else
    TARGET="$WALL_DIR/obsidian-waves.jpg"
fi

printf '%s\n' "$PRESET" > "$STATE_FILE"

# Rasterize SVG -> PNG automatically if swww/swaybg prefers bitmap and rsvg-convert/magick exists
RENDER_TARGET="$TARGET"
if [[ "$TARGET" == *.svg ]]; then
    PNG_CACHE="$WALL_DIR/.cache-$(basename "$TARGET" .svg).png"
    if [[ ! -f "$PNG_CACHE" ]]; then
        if command -v rsvg-convert >/dev/null 2>&1; then
            rsvg-convert -w 2560 -h 1440 "$TARGET" -o "$PNG_CACHE" && RENDER_TARGET="$PNG_CACHE"
        elif command -v magick >/dev/null 2>&1; then
            magick -size 2560x1440 "$TARGET" "$PNG_CACHE" && RENDER_TARGET="$PNG_CACHE"
        fi
    else
        RENDER_TARGET="$PNG_CACHE"
    fi
fi

if command -v swww >/dev/null 2>&1; then
    if ! pgrep -x swww-daemon >/dev/null 2>&1; then
        swww-daemon --format xrgb >/dev/null 2>&1 &
        sleep 0.35
    fi
    swww img "$RENDER_TARGET" --transition-type grow --transition-pos 0.5,0.5 --transition-fps 60 --transition-duration 0.8 || true
elif command -v swaybg >/dev/null 2>&1; then
    pkill -x swaybg >/dev/null 2>&1 || true
    nohup swaybg -i "$RENDER_TARGET" -m fill >/dev/null 2>&1 &
fi

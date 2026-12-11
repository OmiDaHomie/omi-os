#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Headless Hyprland + Quickshell + WayVNC + noVNC Container Entrypoint
# ==============================================================================
set -euo pipefail

# 1. Start system D-Bus & seatd daemon as root
mkdir -p /run/dbus
rm -f /run/dbus/pid /run/seatd.sock
dbus-daemon --system --fork 2>/dev/null || true
seatd -g video -l silent &
sleep 0.5
chmod 660 /run/seatd.sock 2>/dev/null || true

# 2. Prepare runtime script for user 'omi'
cat << 'EOF' > /tmp/start-omi-desktop.sh
#!/usr/bin/env bash
set -euo pipefail

export HOME=/home/omi
export USER=omi
export XDG_RUNTIME_DIR=/tmp/omi-runtime
mkdir -p "$XDG_RUNTIME_DIR" "$HOME/.config/wayvnc"
chmod 700 "$XDG_RUNTIME_DIR"

# Headless Aquamarine / Wayland + CPU Software Rendering Environment
export AQ_BACKEND=headless
export AQ_NO_KMS_REQUIREMENT=1
export WLR_BACKENDS=headless
export WLR_LIBINPUT_NO_DEVICES=1
export WLR_RENDERER_ALLOW_SOFTWARE=1
export LIBGL_ALWAYS_SOFTWARE=1
export GALLIUM_DRIVER=llvmpipe
export EGL_PLATFORM=surfaceless
export SEATD_SOCK=/run/seatd.sock
export XDG_CURRENT_DESKTOP=Hyprland
export XDG_SESSION_TYPE=wayland
export QT_QPA_PLATFORM=wayland
export QT_QUICK_BACKEND=software
export MOZ_ENABLE_WAYLAND=1

# Configure virtual 1600x900 headless display & software cursors
cat << 'HYPR_EOF' > "$HOME/.config/hypr/runtime.conf"
monitor = HEADLESS-1, 1600x900@60, 0x0, 1
monitor = HEADLESS-2, 1600x900@60, 0x0, 1

cursor {
    no_hardware_cursors = true
}
HYPR_EOF

# Configure local WayVNC (bound to container loopback; bridged via noVNC on 6080)
cat << 'VNC_EOF' > "$HOME/.config/wayvnc/config"
address=127.0.0.1
port=5900
enable_auth=false
VNC_EOF

# Launch noVNC HTML5 WebSocket server on port 6080
/opt/novnc/utils/novnc_proxy --vnc 127.0.0.1:5900 --listen 0.0.0.0:6080 >/tmp/novnc.log 2>&1 &

# Launch Hyprland + Quickshell + WayVNC inside a clean D-Bus session
exec dbus-run-session bash -c '
    Hyprland >/tmp/hyprland.log 2>&1 &
    HYPR_PID=$!

    # Wait for Wayland socket to come online
    for i in $(seq 1 40); do
        SOCK=$(ls "$XDG_RUNTIME_DIR"/wayland-* 2>/dev/null | grep -v "\.lock$" | head -n1 || true)
        if [[ -n "$SOCK" ]]; then
            export WAYLAND_DISPLAY=$(basename "$SOCK")
            break
        fi
        sleep 0.25
    done

    sleep 1
    echo "[Omi Live] WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-none}"

    # Ensure at least one headless monitor exists
    OUT_COUNT=$(hyprctl -j monitors 2>/dev/null | jq "length" 2>/dev/null || echo 0)
    if [[ "$OUT_COUNT" -eq 0 ]]; then
        hyprctl output create headless >/dev/null 2>&1 || true
        sleep 0.5
    fi

    HEADLESS_NAME=$(hyprctl -j monitors 2>/dev/null | jq -r ".[0].name // empty" 2>/dev/null || true)
    echo "[Omi Live] Active output: ${HEADLESS_NAME:-default}"

    # Ensure wallpaper & Quickshell are running cleanly
    "$HOME/.config/hypr/wallpapers/apply-wallpaper.sh" obsidian-glow >/tmp/wallpaper.log 2>&1 &
    sleep 0.5
    if ! pgrep -x quickshell >/dev/null 2>&1; then
        quickshell -p "$HOME/.config/quickshell/shell.qml" >/tmp/quickshell.log 2>&1 &
    fi

    # Start WayVNC server attached to headless output
    if [[ -n "$HEADLESS_NAME" ]]; then
        wayvnc --output="$HEADLESS_NAME" 127.0.0.1 5900 >/tmp/wayvnc.log 2>&1 &
    else
        wayvnc 127.0.0.1 5900 >/tmp/wayvnc.log 2>&1 &
    fi

    # Open a welcoming floating terminal showing the Omi OS Fastfetch greeting
    sleep 1.5
    (kitty --title "Welcome to Omi OS" >/tmp/kitty.log 2>&1 || foot --title "Welcome to Omi OS" >/tmp/foot.log 2>&1) &

    wait $HYPR_PID
'
EOF

chmod +x /tmp/start-omi-desktop.sh
chown omi:omi /tmp/start-omi-desktop.sh

exec su - omi -c /tmp/start-omi-desktop.sh

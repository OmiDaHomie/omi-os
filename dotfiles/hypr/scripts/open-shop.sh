#!/usr/bin/env bash
# ============================================================================
# Omi OS — Graphical App Store (KDE Discover + Flathub) Launcher
# Handles missing qqc2-desktop-style (org.kde.desktop QML module) cleanly and
# detaches Discover from any installer terminal so it stays open.
# ============================================================================
set -u

launch_discover() {
    # Discover's QML defaults to org.kde.desktop (from qqc2-desktop-style).
    # On minimal Hyprland installs without Plasma/qqc2-desktop-style, fall back
    # to Qt's built-in Fusion style so DiscoverWindow.qml loads cleanly.
    if [ ! -d /usr/lib/qt6/qml/org/kde/desktop ]; then
        export QT_QUICK_CONTROLS_STYLE="${QT_QUICK_CONTROLS_STYLE:-Fusion}"
    fi

    # Launch detached so closing a parent shell/terminal never sends SIGHUP.
    setsid -f plasma-discover </dev/null >/dev/null 2>&1
}

if command -v plasma-discover >/dev/null 2>&1; then
    # If already running, focus existing window if Hyprland knows about it
    if pgrep -x plasma-discover >/dev/null 2>&1 && command -v hyprctl >/dev/null 2>&1; then
        hyprctl dispatch focuswindow 'class:^(org\.kde\.discover)$' >/dev/null 2>&1 || true
    fi
    launch_discover
    exit 0
fi

# Fallback: first-time installation via Kitty, then detached launch
exec kitty --title "Omi App Installer" -e bash -c '
    echo "Installing Omi OS App Store (KDE Discover + Flathub)..."
    if sudo pacman -S --needed discover flatpak qqc2-desktop-style; then
        if command -v flatpak >/dev/null 2>&1; then
            flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null || true
        fi
        setsid -f "$HOME/.config/hypr/scripts/open-shop.sh" </dev/null >/dev/null 2>&1
        sleep 1
    else
        echo ""
        echo "Installation failed or was cancelled."
        read -r -p "Press Enter to close..." _
    fi
'

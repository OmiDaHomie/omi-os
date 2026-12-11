#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Safe Local Installer & Beginner Safety Net Configurator (Arch Linux)
# Configures:
#   - Official packages + AUR GUI software store (bauh)
#   - Btrfs automatic bootable GRUB snapshots (snapper + snap-pac + grub-btrfs)
#   - Automatic AMD / Intel / NVIDIA Wayland GPU profile (omi-gpu-detect)
#   - Safe backup & symlink of Hyprland, Quickshell, SwayNC, Kitty, GTK, & Zsh
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
DOTFILES_DIR="$REPO_ROOT/dotfiles"
CONFIG_TARGET="${XDG_CONFIG_HOME:-$HOME/.config}"
LOCAL_BIN="$HOME/.local/bin"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$CONFIG_TARGET/omi-os-backup-$TIMESTAMP"

INSTALL_PKGS=1
SETUP_BTRFS=1
USE_COPY=0
DRY_RUN=0

for arg in "$@"; do
    case "$arg" in
        --no-pkgs|--no-packages) INSTALL_PKGS=0 ;;
        --no-btrfs)              SETUP_BTRFS=0 ;;
        --copy)                  USE_COPY=1 ;;
        --dry-run)               DRY_RUN=1 ;;
        -h|--help)
            printf 'Usage: ./scripts/install-local.sh [--no-pkgs] [--no-btrfs] [--copy] [--dry-run]\n'
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n' "$arg" >&2
            exit 1
            ;;
    esac
done

info()  { printf '\033[1;38;2;255;107;74m[Omi OS]\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;38;2;86;211;154m  [OK]\033[0m   %s\n' "$*"; }
warn()  { printf '\033[1;38;2;242;184;102m [WARN]\033[0m  %s\n' "$*"; }

run_cmd() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '  [DRY-RUN] %s\n' "$*"
    else
        "$@"
    fi
}

# ------------------------------------------------------------------------------
# 1. Install Official Arch Linux Packages & GPU Drivers
# ------------------------------------------------------------------------------
PACMAN_PKGS=(
    # Core Desktop & Shell
    hyprland
    hyprlock
    hyprsunset
    quickshell
    swaync
    libnotify
    hyprpolkitagent
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    # Btrfs Safety Net & Update Tools
    btrfs-progs
    snapper
    snap-pac
    grub-btrfs
    inotify-tools
    reflector
    pacman-contrib
    pkgfile
    # Shell & Apps
    zsh
    zsh-completions
    kitty
    dolphin
    kio-extras
    ark
    breeze
    breeze-icons
    gvfs
    gvfs-mtp
    gvfs-smb
    tumbler
    file-roller
    galculator
    firefox
    rofi
    fastfetch
    swaybg
    # Screenshots, Screen Recording, Clipboard & Multi-Monitor GUI
    grim
    slurp
    satty
    wf-recorder
    wl-clipboard
    cliphist
    nwg-displays
    nwg-look
    # Hardware, Printing, Power & Audio
    pciutils
    ntfs-3g
    exfatprogs
    power-profiles-daemon
    cups
    flatpak
    pavucontrol
    nm-connection-editor
    network-manager-applet
    bluez
    bluez-utils
    blueman
    playerctl
    brightnessctl
    jq
    librsvg
    python
    # Qt6 & Theme Assets
    qt6-base
    qt6-declarative
    qt6-wayland
    qt6-svg
    qt6ct
    inter-font
    ttf-jetbrains-mono-nerd
    noto-fonts
    noto-fonts-emoji
    papirus-icon-theme
    gnome-themes-extra
)

if [[ "$INSTALL_PKGS" -eq 1 ]] && command -v pacman >/dev/null 2>&1; then
    info "Installing Omi OS desktop, Btrfs rollback, and QoL packages..."
    run_cmd sudo pacman -S --needed "${PACMAN_PKGS[@]}"

    # Auto-detect GPU vendor and install matching Vulkan / Wayland drivers
    if command -v lspci >/dev/null 2>&1; then
        GPU_LINE="$(lspci -nn 2>/dev/null | grep -Ei 'VGA|3D|Display' || true)"
        if printf '%s' "$GPU_LINE" | grep -qiE 'NVIDIA|\[10de:'; then
            info "Detected NVIDIA GPU — installing nvidia-utils & egl-wayland..."
            run_cmd sudo pacman -S --needed nvidia-utils egl-wayland libva-nvidia-driver || warn "Skipped NVIDIA extra packages."
        elif printf '%s' "$GPU_LINE" | grep -qiE 'AMD|ATI|Radeon|\[1002:'; then
            info "Detected AMD Radeon GPU — installing vulkan-radeon & libva-mesa-driver..."
            run_cmd sudo pacman -S --needed mesa vulkan-radeon libva-mesa-driver || true
        elif printf '%s' "$GPU_LINE" | grep -qiE 'Intel|\[8086:'; then
            info "Detected Intel Graphics — installing vulkan-intel & intel-media-driver..."
            run_cmd sudo pacman -S --needed mesa vulkan-intel intel-media-driver || true
        fi
    fi

    # Enable essential beginner background daemons
    run_cmd sudo systemctl enable --now NetworkManager.service || true
    run_cmd sudo systemctl enable --now bluetooth.service || true
    run_cmd sudo systemctl enable --now cups.service || true
    run_cmd sudo systemctl enable --now power-profiles-daemon.service || true
    run_cmd sudo pkgfile --update || true

    # AUR Packages: bauh (GUI App Store), swww, hyprswitch
    for helper in yay paru; do
        if command -v "$helper" >/dev/null 2>&1; then
            info "Installing GUI Software Store (bauh) & Wayland extras via $helper..."
            run_cmd "$helper" -S --needed bauh swww hyprswitch || warn "Some optional AUR packages skipped."
            break
        fi
    done
fi

# ------------------------------------------------------------------------------
# 2. Configure Btrfs Rollback Pipeline (snapper + snap-pac + grub-btrfs)
# ------------------------------------------------------------------------------
if [[ "$SETUP_BTRFS" -eq 1 ]] && command -v findmnt >/dev/null 2>&1; then
    ROOT_FS="$(findmnt -n -o FSTYPE / 2>/dev/null || echo '')"
    if [[ "$ROOT_FS" == "btrfs" ]]; then
        info "Btrfs root filesystem detected — configuring automatic GRUB rollback snapshots..."
        if [[ ! -f /etc/snapper/configs/root ]]; then
            # Safely handle pre-existing /.snapshots mount if created by archinstall
            if mountpoint -q /.snapshots 2>/dev/null; then
                run_cmd sudo umount /.snapshots || true
                run_cmd sudo rmdir /.snapshots || true
            fi
            run_cmd sudo snapper -c root create-config / || warn "Snapper root config already initialized."
            # Keep beginner-safe retention limits so snapshots never fill disk
            run_cmd sudo snapper -c root set-config \
                TIMELINE_CREATE="yes" \
                TIMELINE_CLEANUP="yes" \
                TIMELINE_LIMIT_HOURLY="5" \
                TIMELINE_LIMIT_DAILY="7" \
                TIMELINE_LIMIT_WEEKLY="2" \
                TIMELINE_LIMIT_MONTHLY="0" \
                TIMELINE_LIMIT_YEARLY="0" || true
        fi
        run_cmd sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer || true
        if [[ -d /boot/grub ]] && command -v grub-mkconfig >/dev/null 2>&1; then
            run_cmd sudo systemctl enable --now grub-btrfsd.service || true
            run_cmd sudo grub-mkconfig -o /boot/grub/grub.cfg || true
            ok "Bootable Btrfs snapshots active in GRUB!"
        fi
    else
        warn "Root filesystem is '$ROOT_FS' (not btrfs) — skipping Snapper/GRUB-Btrfs setup."
    fi
fi

# ------------------------------------------------------------------------------
# 3. Install Omi CLI Safety Utilities (omi-update, omi-reset-ui, omi-gpu-detect)
# ------------------------------------------------------------------------------
info "Installing Omi safety utilities into $LOCAL_BIN ..."
run_cmd mkdir -p "$LOCAL_BIN"
run_cmd chmod +x \
    "$REPO_ROOT/scripts/omi-update" \
    "$REPO_ROOT/scripts/omi-reset-ui" \
    "$REPO_ROOT/scripts/omi-gpu-detect" \
    "$DOTFILES_DIR/hypr/scripts/"*.sh \
    "$DOTFILES_DIR/hypr/wallpapers/apply-wallpaper.sh" \
    "$DOTFILES_DIR/kitty/omi-greeting.sh"

for tool in omi-update omi-reset-ui omi-gpu-detect; do
    run_cmd ln -sf "$REPO_ROOT/scripts/$tool" "$LOCAL_BIN/$tool"
done

# Also populate /etc/skel/.config as pristine fallback for omi-reset-ui if sudo available
if command -v sudo >/dev/null 2>&1 && [[ "$DRY_RUN" -eq 0 ]]; then
    sudo mkdir -p /etc/skel/.config
    sudo cp -a "$DOTFILES_DIR/hypr" "$DOTFILES_DIR/quickshell" /etc/skel/.config/ 2>/dev/null || true
fi

# ------------------------------------------------------------------------------
# 4. Backup Existing Configs & Link Omi OS Dotfiles
# ------------------------------------------------------------------------------
run_cmd mkdir -p "$CONFIG_TARGET"

MODULES=(hypr quickshell swaync kitty fastfetch rofi gtk-3.0 gtk-4.0 qt6ct zsh)
BACKED_UP=0

for mod in "${MODULES[@]}"; do
    SRC="$DOTFILES_DIR/$mod"
    [[ ! -d "$SRC" ]] && continue
    DST="$CONFIG_TARGET/$mod"

    if [[ -L "$DST" ]] && [[ "$(readlink -f "$DST")" == "$(readlink -f "$SRC")" ]]; then
        ok "$DST is already linked to Omi OS."
        continue
    fi

    if [[ -e "$DST" || -L "$DST" ]]; then
        if [[ "$BACKED_UP" -eq 0 ]]; then
            info "Creating safe backup of existing configs in $BACKUP_DIR"
            run_cmd mkdir -p "$BACKUP_DIR"
            BACKED_UP=1
        fi
        run_cmd mv "$DST" "$BACKUP_DIR/$mod"
        warn "Backed up previous $mod -> $BACKUP_DIR/$mod"
    fi

    if [[ "$USE_COPY" -eq 1 ]]; then
        run_cmd cp -a "$SRC" "$DST"
        ok "Copied $mod -> $DST"
    else
        run_cmd ln -s "$SRC" "$DST"
        ok "Symlinked $DST -> $SRC"
    fi
done

# Run GPU auto-detection into ~/.config/hypr/gpu.conf
run_cmd "$REPO_ROOT/scripts/omi-gpu-detect" "$CONFIG_TARGET/hypr/gpu.conf"

# ------------------------------------------------------------------------------
# 5. Wire Zsh Plain-English Error Helper & Terminal Greeting
# ------------------------------------------------------------------------------
export PATH="$LOCAL_BIN:$PATH"

if [[ "$DRY_RUN" -eq 0 ]]; then
    touch "$HOME/.zshrc"
    if ! grep -Fq "omi-helper.zsh" "$HOME/.zshrc"; then
        info "Wiring Plain-English Zsh Error Helper into ~/.zshrc"
        cat << 'EOF' >> "$HOME/.zshrc"

# Omi OS — Plain-English Arch Error Helper & Terminal Greeting
export PATH="$HOME/.local/bin:$PATH"
[[ -f "$HOME/.config/zsh/omi-helper.zsh" ]] && source "$HOME/.config/zsh/omi-helper.zsh"
[[ -f "$HOME/.config/kitty/omi-greeting.sh" ]] && source "$HOME/.config/kitty/omi-greeting.sh"
EOF
    fi

    if [[ -f "$HOME/.bashrc" ]] && ! grep -Fq "omi-greeting.sh" "$HOME/.bashrc"; then
        printf '\nexport PATH="$HOME/.local/bin:$PATH"\n[[ -f "$HOME/.config/kitty/omi-greeting.sh" ]] && source "$HOME/.config/kitty/omi-greeting.sh"\n' >> "$HOME/.bashrc"
    fi
fi

if command -v gsettings >/dev/null 2>&1 && [[ "$DRY_RUN" -eq 0 ]]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
fi

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && [[ "$DRY_RUN" -eq 0 ]]; then
    info "Reloading active Hyprland & Quickshell session..."
    hyprctl reload >/dev/null 2>&1 || true
    pkill -x quickshell >/dev/null 2>&1 || true
    nohup quickshell -p "$CONFIG_TARGET/quickshell/shell.qml" >/dev/null 2>&1 &
fi

printf '\n'
info "Omi OS Beginner-First Safety & QoL Suite installed!"
printf '  • Safe system update anytime :  omi-update\n'
printf '  • One-click desktop UI reset :  omi-reset-ui\n'
printf '  • First-boot Welcome Wizard  :  launches automatically on first login!\n\n'

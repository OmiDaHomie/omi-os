#!/usr/bin/env bash
# ==============================================================================
# Omi OS — Bootable Arch Linux Live ISO Builder (mkarchiso pipeline)
# Usage:
#   sudo ./scripts/build-iso.sh [output_dir]
# Produces:
#   ./out/omi-os-<YYYY.MM.DD>-x86_64.iso
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OUT_DIR="${1:-$REPO_ROOT/out}"
BUILD_ROOT="${OMI_BUILD_ROOT:-/tmp/omi-iso-build}"
STAGE_PROFILE="$BUILD_ROOT/profile"
WORK_DIR="$BUILD_ROOT/work"

info() { printf '\033[1;38;2;255;107;74m[Omi ISO]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[ERROR]\033[0m   %s\n' "$*" >&2; exit 1; }

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    err "mkarchiso requires root privileges. Please run: sudo ./scripts/build-iso.sh"
fi

if ! command -v mkarchiso >/dev/null 2>&1; then
    err "mkarchiso not found. Install it first on Arch Linux with: sudo pacman -S archiso"
fi

RELENG_DIR="/usr/share/archiso/configs/releng"
if [[ ! -d "$RELENG_DIR" ]]; then
    err "Official archiso releng template not found at $RELENG_DIR."
fi

info "Cleaning previous staging directory ($BUILD_ROOT)..."
rm -rf "$STAGE_PROFILE" "$WORK_DIR"
mkdir -p "$STAGE_PROFILE" "$WORK_DIR" "$OUT_DIR"

# 1. Seed upstream bootloader support files (syslinux modules, grub loopback, efiboot)
info "Seeding base archiso releng bootloader structure..."
cp -a "$RELENG_DIR"/. "$STAGE_PROFILE"/

# 2. Overlay Omi OS archiso profile (packages.x86_64, profiledef.sh, grub/efiboot/syslinux, airootfs)
info "Applying Omi OS ArchISO profile and live session configs..."
cp -a "$REPO_ROOT/archiso"/. "$STAGE_PROFILE"/

# 3. Bundle Omi OS dotfiles & CLI safety tools into airootfs
info "Bundling Omi OS Hyprland, Quickshell, SwayNC, Zsh & safety scripts..."
SKEL_CFG="$STAGE_PROFILE/airootfs/etc/skel/.config"
USR_BIN="$STAGE_PROFILE/airootfs/usr/local/bin"
mkdir -p "$SKEL_CFG" "$USR_BIN"
cp -a "$REPO_ROOT/dotfiles"/. "$SKEL_CFG"/
cp -a "$REPO_ROOT/scripts/omi-update" "$REPO_ROOT/scripts/omi-reset-ui" "$REPO_ROOT/scripts/omi-gpu-detect" "$REPO_ROOT/scripts/omi-install" "$REPO_ROOT/scripts/omi-live-session" "$REPO_ROOT/scripts/omi-sync" "$USR_BIN"/

cat << 'ZSHRC_EOF' > "$STAGE_PROFILE/airootfs/etc/skel/.zshrc"
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
PROMPT='%F{#FF6B4A}%B%n@omi%b%f %F{#A3ABC0}%~%f %F{#E05A36}❯%f '
[[ -f "$HOME/.config/zsh/omi-helper.zsh" ]] && source "$HOME/.config/zsh/omi-helper.zsh"
[[ -f "$HOME/.config/kitty/omi-greeting.sh" ]] && source "$HOME/.config/kitty/omi-greeting.sh"
ZSHRC_EOF

chmod +x \
    "$USR_BIN/omi-update" \
    "$USR_BIN/omi-reset-ui" \
    "$USR_BIN/omi-gpu-detect" \
    "$USR_BIN/omi-install" \
    "$USR_BIN/omi-live-session" \
    "$USR_BIN/omi-sync" \
    "$SKEL_CFG/hypr/scripts/"*.sh \
    "$SKEL_CFG/hypr/wallpapers/apply-wallpaper.sh" \
    "$SKEL_CFG/kitty/omi-greeting.sh"

# 3b. Enable core services via native systemd symlink trees (replaces deprecated customize_airootfs.sh)
SYS_DIR="$STAGE_PROFILE/airootfs/etc/systemd/system"
WANTS="$SYS_DIR/multi-user.target.wants"
mkdir -p "$WANTS"
for svc in NetworkManager bluetooth cups power-profiles-daemon; do
    ln -sf "/usr/lib/systemd/system/${svc}.service" "$WANTS/${svc}.service"
done
# Remove releng's getty@tty1 autologin so it never collides with greetd on vt=1
rm -rf "$SYS_DIR/getty@tty1.service.d"
ln -sf /dev/null "$SYS_DIR/getty@tty1.service"
ln -sf /usr/lib/systemd/system/greetd.service "$SYS_DIR/display-manager.service"
ln -sf /usr/lib/systemd/system/graphical.target "$SYS_DIR/default.target"

# 4. Build the bootable ISO via mkarchiso
info "Building bootable Omi OS ISO image (this may take several minutes)..."
mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$STAGE_PROFILE"

ISO_FILE="$(ls -1t "$OUT_DIR"/omi-os-*.iso 2>/dev/null | head -n1 || true)"
printf '\n'
info "Build succeeded!"
if [[ -n "$ISO_FILE" ]]; then
    printf '  Bootable ISO: %s\n' "$ISO_FILE"
    printf '  Test in QEMU: qemu-system-x86_64 -enable-kvm -m 4G -smp 4 -vga virtio -cdrom "%s"\n\n' "$ISO_FILE"
fi

#!/usr/bin/env bash
# shellcheck disable=SC2034
# ==============================================================================
# Omi OS — ArchISO Profile Definition (profiledef.sh)
# ==============================================================================

iso_name="omi-os"
iso_label="OMI_OS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Omi OS <https://github.com/omi-os/omi-os>"
iso_application="Omi OS Live & Installation Medium"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=(
    'bios.syslinux'
    'uefi.grub'
)
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
    ["/etc/sudoers.d/00-omi"]="0:0:440"
    ["/root"]="0:0:750"
    ["/usr/local/bin/omi-update"]="0:0:755"
    ["/usr/local/bin/omi-reset-ui"]="0:0:755"
    ["/usr/local/bin/omi-gpu-detect"]="0:0:755"
    ["/usr/local/bin/omi-install"]="0:0:755"
    ["/usr/local/bin/omi-live-session"]="0:0:755"
    ["/usr/local/bin/omi-sync"]="0:0:755"
)

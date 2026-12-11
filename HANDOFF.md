# Omi OS — Cross-OS Antigravity Handoff

Use this file to brief an Antigravity instance running **inside Omi OS (Arch Linux)** so it has full context from the Windows build session and can diagnose/fix issues live on hardware.

## Hardware & Dual-Boot Layout
- **Motherboard:** ASUS TUF GAMING B650-PLUS (UEFI, Secure Boot OFF / `Other OS`)
- **GPUs:** AMD Radeon RX 9070 XT (dGPU) + AMD Radeon Graphics (Ryzen iGPU)
- **Keyboard:** 67% layout (no dedicated F-row or `~` without `Fn`)
- **Disk (`KINGSTON SFYRD2000G` 2 TB NVMe, `/dev/nvme0n1`):**
  - `p1`: 16 MB Microsoft Reserved
  - `p2`: 1.5 TB NTFS — Windows `C:` (*Stefan Cel Mare*)
  - `p3`: 600 MB FAT32 — Shared UEFI System Partition (`/boot/efi`)
  - `p4`: 335 GB Btrfs — **Omi OS** (`@`, `@home`, `@snapshots`)

## Repository & Installed Paths
- **Windows repo path (accessible from Omi OS by mounting `p2`):**
  `/mnt/win/Users/vladi/.gemini/antigravity/scratch/omi-os`
- **Installed live configs on Omi OS:**
  - Hyprland: `~/.config/hypr/` (`hyprland.conf`, `autostart.conf`, `look.conf`, `input.conf`, `keybinds.conf`, `rules.conf`, `mode.conf`, `gpu.conf`, `runtime.conf`)
  - Quickshell: `~/.config/quickshell/` (`shell.qml`, `Theme.qml`, `ShellState.qml`, `TopBar.qml`, `Dock.qml`, `ControlCenter.qml`, `Launcher.qml`, `Widgets.qml`, `DesktopSurface.qml`, `CheatSheet.qml`, `ClipboardPopup.qml`, `TaskManager.qml`, `AppUninstaller.qml`, `InstallWizard.qml`, `WelcomeWizard.qml`)
  - Safety / CLI tools: `/usr/local/bin/omi-{install,update,reset-ui,gpu-detect,live-session}`

## Already Fixed in `omi-os-2026.12.11-x86_64.iso`
1. `scripts/omi-install`: Dual-boot partition mode (`--mode dualboot`), `wipefs` + `udevadm settle` + explicit `mount -t btrfs`, `fuser -km /mnt` + lazy unmount fallback, clean GRUB (`GRUB_DISTRIBUTOR="Omi OS"`, `GRUB_SAVEDEFAULT=true`, `os-prober`, stripped `(EFI BootNext)` clutter).
2. `dotfiles/quickshell/*.qml`: Fixed 64 float-to-int QML property assignments (`font.pixelSize`, etc.) that caused `DesktopSurface.qml:184` startup crash.
3. `dotfiles/hypr/`: Hardened `autostart.conf` (wallpaper + Quickshell log to `/tmp/omi-quickshell.log` + `notify-send` on crash) and `keybinds.conf` (`rofi` fallback + 67% keyboard bindings).

## First Diagnostic Commands for Linux Antigravity
Run these first to inspect live errors on Omi OS:
```bash
hyprctl configerrors
cat /tmp/omi-quickshell.log
quickshell -p ~/.config/quickshell/shell.qml
journalctl -b -p err --no-pager | tail -n 40
```

## Visual Vision & Interactive Reference
Read the walkthrough video or individual screenshots with `read_file` to see the exact target look & feel:
- `docs/vision/omi-os-vision-walkthrough.mp4` — 25s live interactive 720p H.264 recording (clicking Dashboard tabs, minimize/close, Dolphin, App Store, Trashcan App Uninstaller, Top-Right Power/Monitor Settings menu, and Spotlight Launcher)
- `docs/vision/01-target-desktop-mockup.jpg` — Primary desktop aesthetic (obsidian/slate dark glass, coral accents, slim 34px top bar, centered dashboard with radial gauges, bottom dock, obsidian-copper wave wallpaper)
- `docs/vision/02-target-dolphin-mockup.jpg` — Target Dolphin file manager look
- `docs/vision/03-demo-desktop-and-dolphin.png` — Live interactive preview showing desktop + Dolphin
- `docs/vision/04-demo-app-uninstaller.png` — Trashcan click → "Which app would you like to delete?" modal
- `docs/vision/05-demo-app-store.png` — App Store (`bauh` / Flatpak / AUR) experience
- `docs/vision/06-demo-dock-reorder.png` — Drag-to-reorder bottom dock icons
- `preview/` — Full interactive HTML/CSS/JS prototype (`node preview/server.js` → `http://localhost:4173`)

## Syncing Fixes Back to the Repo
- Make fixes in `~/.config/` and test live immediately (`hyprctl reload` / restart `quickshell`).
- To sync fixes back to the Windows repo (only if Windows Fast Startup is OFF), mount `p2` or push/pull via a shared Git repo, and log any new findings at the bottom of this file.

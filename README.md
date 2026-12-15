# Omi OS

> **"Zero-Friction Hyprland"** — A sleek, dark-mode Arch Linux desktop powered by **Hyprland** and **Quickshell**, crafted to be effortless and intuitive to pilot with either a mouse/trackpad or familiar shortcuts.

![Omi OS Desktop & Dolphin Preview](docs/vision/03-demo-desktop-and-dolphin.png)

---

## Core UX Philosophy: "Hyprland's Customizability + Windows' Ease of Use"

Newcomers to tiling window managers shouldn't have to memorize Vim motions or edit text files just to change mouse speed, corner roundness, or Wi-Fi. **Omi OS** bridges Windows muscle-memory with Hyprland's fluid compositing and infinite hackability:

- **1-Click "Auto-Tile ↔ Windows Floating" Mode Switch** — Toggle anytime between Hyprland's dynamic dwindle tiling and classic Windows overlapping/floating windows (with magnetic edge snapping) right from the Top Bar, Control Center, or `Win + Shift + Space`.
- **Real Windows Taskbar & Minimize Behavior (`Win + D`, `Win + M`)** — Click **`—`** on the Top Bar or click an active app's Dock icon to minimize it cleanly into the Dock (`special:minimized`), click again to restore, or press **`Win + D`** (or the bottom-right Dock sliver) to show the desktop.
- **Desktop Right-Click Context Menu** — Right-click anywhere on empty wallpaper for instant access to *Personalize*, *Hyprland Studio*, *Window Mode*, *Open Terminal*, *File Explorer*, and *Task Manager*.
- **Hyprland Studio Live Customizer** — Tune **Accent & Border Glow Palettes**, **Corner Roundness** (`0–22px`), **Inner/Outer Window Gaps**, **Border Thickness**, **Kawase Frosted Blur Strength**, and **Spring Animations** visually via sliders—while cleanly persisting standard Hyprland syntax to `~/.config/hypr/runtime.conf`.
- **Click-to-Focus (`follow_mouse = 2`) & Drag-Any-Border (`resize_on_border = true`)** — Moving toward the Top Bar or Dock never hijacks window focus, and every window edge/corner can be grabbed and resized naturally with your mouse.
- **Built-in `Win + V` Clipboard History & `Ctrl + Shift + Esc` Task Manager** — Visual Quickshell overlays for everyday Windows workflows out of the box.

---

## Mouse & Keyboard Controls

Press **`Super + ?`** (or click the **`?`** button in the Top Bar) at any time to summon the floating on-screen **Cheat Sheet**.

| Input / Shortcut | Action |
| :--- | :--- |
| **Drag Any Window Edge / Corner** | Resize any floating or tiled window |
| **`Super` + Left-Click Drag** | Move any window from anywhere inside it |
| **`Super` + Right-Click Drag** | Resize any window from anywhere inside it |
| **3-Finger Trackpad Swipe** | Glide horizontally between workspaces |
| **`Super` (Tap) or `Alt + Space`** | Open Omi Spotlight App Launcher |
| **`Super + Enter`** | Open Terminal (`kitty`) |
| **`Super + E`** | Open File Manager (`thunar`) |
| **`Super + B`** | Open Default Web Browser |
| **`Super + Q` or `Alt + F4`** | Close active window |
| **`Super + Space`** | Toggle Floating / Tiling on active window |
| **`Super + F`** | Toggle Maximize (keeps Top Bar & Dock visible) |
| **`Alt + Tab`** | Visual Window Switcher (`hyprswitch` / styled `rofi`) |
| **`Super + Arrow Keys`** | Move focus Left / Right / Up / Down |
| **`Super + Shift + Arrow Keys`** | Snap floating window to screen halves or move tiled window |
| **`Super + 1..4`** | Switch to Workspace 1–4 (or click Top Bar pills) |
| **`Super + I`** | Open Visual Control Center |
| **`Super + ?` (`Super + /`)** | Toggle On-Screen Keybind Cheat Sheet |

---

## Visual & Shell Architecture

### Obsidian Glass & Warm Coral Palette
- **Base Obsidian:** `#0F1116`
- **Elevated Frosted Glass:** `#181B22` at `80%` opacity paired with 3-pass Hyprland Kawase blur
- **Glass Borders:** `1px solid rgba(255, 255, 255, 0.08)` with `14px` rounded corners
- **Warm Coral Accents:** `#E05A36` → `#FF6B4A`

### Quickshell Components (`dotfiles/quickshell/`)
1. **`TopBar.qml`** — Clickable `"Omi OS"` launcher pill, `[ 1 ] [ 2 ] [ 3 ] [ 4 ]` workspace pills (with scroll-wheel cycling), active window title with 1-click **Float** & **Close** buttons, live clock with interactive **Calendar Popup**, StatusNotifierItem system tray, Wi-Fi/Bluetooth pill, inline **Volume Slider**, **`?` Cheat Sheet** button, and **Power Menu**.
2. **`Dock.qml`** — Centered translucent bottom dock with click-to-launch/focus icons (*App Launcher, Terminal, Files, Browser, Code Editor, Control Center, Trash*), hover tooltips, and active running indicator dots.
3. **`ControlCenter.qml`** — Visual settings drawer for 1-click *Obsidian Dark / Arctic Light* switching, wallpaper presets, Wi-Fi & Bluetooth toggles, PipeWire audio output device selection, and live mouse/trackpad speed sliders (persisted automatically to `~/.config/hypr/runtime.conf`).
4. **`Launcher.qml`** — Instant searchable Spotlight-style overlay indexing installed Freedesktop `.desktop` applications (`DesktopEntries.applications`).
5. **`Widgets.qml`** — Right-side desktop glass cards showing live delta CPU & RAM meters, MPRIS media playback controls, and a monthly calendar card.
6. **`CheatSheet.qml`** — Floating 2×2 reference modal displaying mouse controls and beginner-friendly shortcuts at a glance.

---

## Architecture & Tradeoffs

- **Quickshell QML Shell + Persistent Hyprland `runtime.conf`:** Visual controls (`TopBar`, `Dock`, `ControlCenter`, `Hyprland Studio`) write standard Hyprland syntax directly into `~/.config/hypr/runtime.conf` and dispatch live changes via `hyprctl`.
  - *Tradeoff:* Users get instant GUI sliders for blur, gaps, animations, and tiling/floating mode without losing plain-text dotfile hackability.
- **Bounded Telemetry & IPC (`ShellState.qml`):** System status queries (`bluetoothctl`, `nmcli`, `wpctl`) run with explicit timeouts so a stalled peripheral daemon never freezes the top bar or control center.
- **Reproducible ArchISO + Browser Simulator (`preview/`):** Ships both a live bootable `mkarchiso` profile (with a 3-step installer and Discover + Flathub store) and an interactive HTML/JS desktop simulator for rapid UI iteration on Windows/macOS without spinning up a VM.

---

## Repository Structure

```text
omi-os/
├── archiso/                  # Custom ArchISO live profile (packages.x86_64, profiledef.sh, airootfs)
├── dotfiles/
│   ├── hypr/                 # Modular hyprland.conf (look.conf, input.conf, keybinds.conf, rules.conf)
│   ├── quickshell/           # shell.qml, Theme, ShellState, TopBar, Dock, ControlCenter, Launcher, Widgets, CheatSheet
│   ├── kitty/                # Acrylic dark terminal + Omi OS Fastfetch greeting hook
│   ├── fastfetch/            # Custom Omi OS logo & coral system summary
│   ├── rofi/                 # Matching obsidian glass Alt+Tab window switcher theme
│   ├── gtk-3.0/              # Matching dark obsidian & coral GTK3 theme
│   └── gtk-4.0/              # Matching dark glass Libadwaita / GTK4 overrides
├── scripts/
│   ├── install-local.sh      # Safe, backup-first installer & symlinker for existing Arch systems
│   └── build-iso.sh          # Builds bootable omi-os-<date>-x86_64.iso via mkarchiso
└── README.md
```

---

## Quick Start

### Option A: Install on an Existing Arch Linux System

`install-local.sh` installs required packages from official Arch `[extra]` repositories, safely backs up any existing configs into `~/.config/omi-os-backup-<timestamp>/`, and symlinks the Omi OS desktop:

```bash
git clone https://github.com/OmiDaHomie/omi-os.git
cd omi-os

# Preview changes safely first (optional):
./scripts/install-local.sh --dry-run

# Full install (official packages + symlinked dotfiles):
./scripts/install-local.sh

# Dotfiles-only symlink (skip pacman):
./scripts/install-local.sh --no-pkgs
```

### Option B: Build a Bootable Live ISO (`omi-os.iso`)

On any Arch Linux host with `archiso` installed (`sudo pacman -S archiso`):

```bash
sudo ./scripts/build-iso.sh
```

The bootable hybrid BIOS/UEFI image is written to `./out/omi-os-<YYYY.MM.DD>-x86_64.iso` and boots straight into the live Omi OS Hyprland + Quickshell desktop as user `omi` (passwordless `sudo`, `archinstall` included).

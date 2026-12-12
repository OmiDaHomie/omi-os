pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// ============================================================================
// Omi OS — Live System State, Hardware Telemetry & Beginner Safety Controller
// Polls /sys/class/hwmon, /proc/stat, /proc/meminfo, df, PipeWire & Network,
// and coordinates WelcomeWizard, Action Launcher, and Safety Recovery tools.
// ============================================================================
Singleton {
    id: state

    // ------------------------------------------------------------------------
    // Overlay / Modal Visibility Flags
    // ------------------------------------------------------------------------
    property bool welcomeWizardOpen: false
    property bool launcherOpen: false
    property bool controlCenterOpen: false
    property int controlCenterTab: 0 // 0 = Dashboard, 1 = System & Safety, 2 = Studio & Audio
    property bool cheatSheetOpen: false
    property bool calendarPopupOpen: false
    property bool powerMenuOpen: false
    property bool clipboardOpen: false
    property bool taskManagerOpen: false
    property bool uninstallerOpen: false
    property bool installerOpen: false
    property bool isLiveIso: false
    property bool desktopMenuOpen: false
    property real desktopMenuX: 200
    property real desktopMenuY: 200

    function closeAllPopups() {
        launcherOpen = false;
        controlCenterOpen = false;
        cheatSheetOpen = false;
        calendarPopupOpen = false;
        powerMenuOpen = false;
        clipboardOpen = false;
        taskManagerOpen = false;
        uninstallerOpen = false;
        installerOpen = false;
        desktopMenuOpen = false;
    }

    function toggleLauncher() {
        const next = !launcherOpen;
        closeAllPopups();
        launcherOpen = next;
    }

    function toggleControlCenter(tabIndex) {
        const next = !controlCenterOpen || (tabIndex !== undefined && controlCenterTab !== tabIndex);
        closeAllPopups();
        if (tabIndex !== undefined) controlCenterTab = tabIndex;
        controlCenterOpen = next;
        if (next) refreshSystemStatus();
    }

    function toggleCheatSheet() {
        const next = !cheatSheetOpen;
        closeAllPopups();
        cheatSheetOpen = next;
    }

    function toggleCalendar() {
        const next = !calendarPopupOpen;
        closeAllPopups();
        calendarPopupOpen = next;
    }

    function togglePowerMenu() {
        const next = !powerMenuOpen;
        closeAllPopups();
        powerMenuOpen = next;
    }

    function toggleClipboard() {
        const next = !clipboardOpen;
        closeAllPopups();
        clipboardOpen = next;
        if (next) refreshClipboard();
    }

    function toggleTaskManager() {
        const next = !taskManagerOpen;
        closeAllPopups();
        taskManagerOpen = next;
        if (next) refreshProcesses();
    }

    function toggleUninstaller() {
        const next = !uninstallerOpen;
        closeAllPopups();
        uninstallerOpen = next;
    }

    function uninstallApp(appName, binaryPath) {
        closeAllPopups();
        const bin = String(binaryPath || "").replace(/[^a-zA-Z0-9._\/-]/g, "");
        const script = "BIN='" + bin + "'; " +
                       "PKG=$(command -v \"$BIN\" >/dev/null 2>&1 && pacman -Qoq \"$(command -v \"$BIN\")\" 2>/dev/null || true); " +
                       "if [ -n \"$PKG\" ]; then echo \"Removing package: $PKG\"; sudo pacman -Rns \"$PKG\"; " +
                       "else echo \"Could not auto-detect Arch package for " + appName.replace(/'/g, "") + ". Try: yay -Rns <pkg>\"; fi; " +
                       "read -p \"Press Enter to close...\" _";
        Quickshell.execDetached(["kitty", "--title", "Uninstall " + appName, "-e", "sh", "-c", script]);
    }

    function openInstaller() {
        closeAllPopups();
        installerOpen = true;
    }

    function openWelcomeWizard() {
        closeAllPopups();
        welcomeWizardOpen = true;
    }

    function openDesktopMenu(xPos, yPos) {
        closeAllPopups();
        desktopMenuX = xPos;
        desktopMenuY = yPos;
        desktopMenuOpen = true;
    }

    // ------------------------------------------------------------------------
    // External IPC (`qs ipc call omi <action>`)
    // ------------------------------------------------------------------------
    IpcHandler {
        target: "omi"

        function toggleLauncher(): void { state.toggleLauncher(); }
        function toggleControlCenter(): void { state.toggleControlCenter(0); }
        function toggleSafety(): void { state.toggleControlCenter(1); }
        function toggleStudio(): void { state.toggleControlCenter(2); }
        function toggleCheatSheet(): void { state.toggleCheatSheet(); }
        function toggleCalendar(): void { state.toggleCalendar(); }
        function togglePowerMenu(): void { state.togglePowerMenu(); }
        function toggleClipboard(): void { state.toggleClipboard(); }
        function toggleTaskManager(): void { state.toggleTaskManager(); }
        function openWelcome(): void { state.openWelcomeWizard(); }
        function openInstaller(): void { state.openInstaller(); }
        function closeAll(): void { state.closeAllPopups(); }
    }

    // ------------------------------------------------------------------------
    // First-Boot Welcome Check (~/.config/omi-os/.welcomed)
    // ------------------------------------------------------------------------
    Process {
        id: welcomeCheckProc
        command: ["sh", "-c", "if [ -d /run/archiso ]; then echo 'LIVE_ISO'; elif [ -f \"$HOME/.config/omi-os/.welcomed\" ]; then echo 'WELCOMED'; else echo 'FIRST_BOOT'; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const res = this.text.trim();
                if (res === "LIVE_ISO") {
                    state.isLiveIso = true;
                    state.installerOpen = true;
                } else if (res === "FIRST_BOOT") {
                    state.welcomeWizardOpen = true;
                }
            }
        }
    }

    function completeWelcomeWizard(selectedBundles) {
        welcomeWizardOpen = false;
        runShell("mkdir -p \"$HOME/.config/omi-os\" && date > \"$HOME/.config/omi-os/.welcomed\"");

        if (selectedBundles && selectedBundles.length > 0) {
            const pkgs = selectedBundles.join(" ");
            const installCmd =
                "if command -v yay >/dev/null 2>&1; then yay -S --needed " + pkgs + "; " +
                "elif command -v paru >/dev/null 2>&1; then paru -S --needed " + pkgs + "; " +
                "else sudo pacman -S --needed " + pkgs + "; fi; " +
                "printf '\\n✓ App bundle installation finished! Press Enter to close...'; read -r _";
            runShell("kitty --title 'Omi OS — Installing Starter Apps' -e sh -c \"" + installCmd + "\"");
        }
    }

    // ------------------------------------------------------------------------
    // Live Hardware Radial Telemetry (/sys/class/hwmon & /proc/meminfo & df)
    // ------------------------------------------------------------------------
    property string timeString: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateString: Qt.formatDateTime(new Date(), "ddd, MMM d")
    property string fullDateHeader: Qt.formatDateTime(new Date(), "dddd, MMMM d, yyyy")

    // Default hybrid floating mode for beginner comfort ("floating" or "tiling")
    property string desktopMode: "floating"

    property string activeWindowTitle: "Omi OS Desktop"
    property string activeWindowClass: ""
    property bool activeWindowFloating: false
    property bool hasActiveWindow: false
    property var runningClasses: ({})
    property var minimizedClasses: ({})
    property var minimizedWindows: []

    property int cpuPercent: 0
    property int cpuTempC: 0
    property int gpuUsagePercent: 0
    property int gpuTempC: 0
    property int ramPercent: 0
    property string ramUsedGiB: "--"
    property string ramTotalGiB: "--"
    property string ramLabel: "-- / -- GiB"
    property string storageTotalGiB: "--"

    property bool hasBattery: false
    property int batteryPercent: 100
    property int volumePercent: 68
    property bool volumeMuted: false
    property var audioSinks: []

    property bool wifiEnabled: true
    property string wifiSsid: "Connected"
    property bool bluetoothEnabled: true
    property string bluetoothStatus: "Ready"
    property bool recordingActive: false

    property var clipboardItems: []
    property var topProcesses: []

    // ------------------------------------------------------------------------
    // Hyprland Studio Live Properties
    // ------------------------------------------------------------------------
    property real mouseSensitivity: 0.0
    property real touchpadSpeed: 0.9
    property string currentWallpaper: "obsidian-waves"

    property int cornerRounding: 14
    property int gapsIn: 6
    property int gapsOut: 12
    property int borderSize: 1
    property int blurSize: 8
    property bool animationsEnabled: true

    // ------------------------------------------------------------------------
    // Beginner Safety Net, Screenshot, Screen Record & Display Actions
    // ------------------------------------------------------------------------
    function runShell(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function runSafeSystemUpdate() {
        closeAllPopups();
        runShell("export PATH=\"$HOME/.local/bin:/usr/local/bin:$PATH\"; command -v omi-update >/dev/null 2>&1 && omi-update || kitty --title 'Omi Safe System Update' -e sh -c 'sudo pacman -Syu; read -p \"Done! Press Enter...\" _'");
    }

    function createManualSnapshot() {
        closeAllPopups();
        const cmd = "if command -v snapper >/dev/null 2>&1; then " +
                    "  pkexec snapper -c root create -d 'Manual Omi OS Snapshot' && " +
                    "  notify-send 'Btrfs Snapshot Created' 'New bootable recovery point added to GRUB.' || " +
                    "  notify-send 'Snapshot Skipped' 'Root filesystem is not Btrfs or authorization was cancelled.'; " +
                    "else notify-send 'Snapper Not Installed' 'Install snapper & grub-btrfs to use Btrfs snapshots.'; fi";
        runShell(cmd);
    }

    function resetDesktopConfig() {
        closeAllPopups();
        runShell("export PATH=\"$HOME/.local/bin:/usr/local/bin:$PATH\"; omi-reset-ui --yes");
    }

    function openDisplayArrangement() {
        closeAllPopups();
        runShell("nwg-displays || notify-send 'nwg-displays' 'Install nwg-displays to arrange monitors visually.'");
    }

    function openSoftwareStore() {
        closeAllPopups();
        runShell("plasma-discover || bauh || kitty --title 'Omi App Installer' -e sh -c 'sudo pacman -S --needed discover flatpak && plasma-discover'");
    }

    function syncOmiOs() {
        closeAllPopups();
        Quickshell.execDetached(["kitty", "--title", "Omi OS — Sync & Repair", "-e", "sh", "-c", "omi-sync || bash ~/omi-os/scripts/omi-sync; echo ''; read -p 'Press Enter to close...' _"]);
    }

    function takeAnnotatedScreenshot() {
        closeAllPopups();
        runShell("mkdir -p \"$HOME/Pictures/Screenshots\"; " +
                 "OUT=\"$HOME/Pictures/Screenshots/omi-$(date +%Y%m%d-%H%M%S).png\"; " +
                 "if command -v satty >/dev/null 2>&1; then grim -g \"$(slurp)\" - | satty --filename - --copy-command wl-copy --output-filename \"$OUT\"; " +
                 "else grim -g \"$(slurp)\" - | tee \"$OUT\" | wl-copy && notify-send 'Screenshot Saved' \"$OUT\"; fi");
    }

    function toggleScreenRecording() {
        closeAllPopups();
        if (recordingActive) {
            recordingActive = false;
            runShell("pkill -INT -x wf-recorder && notify-send 'Screen Recording Saved' 'Saved to ~/Videos/'");
        } else {
            recordingActive = true;
            runShell("mkdir -p \"$HOME/Videos\"; OUT=\"$HOME/Videos/omi-record-$(date +%Y%m%d-%H%M%S).mp4\"; " +
                     "notify-send 'Recording Started' 'Select region or screen. Search \"Record Screen\" again to stop.'; " +
                     "wf-recorder -g \"$(slurp)\" -f \"$OUT\"");
        }
    }

    // ------------------------------------------------------------------------
    // Window & Mode Actions (Live Hyprctl Reload)
    // ------------------------------------------------------------------------
    function taskbarClickApp(classPattern, launchCommand) {
        const safeRe = classPattern.replace(/'/g, "");
        const safeCmd = launchCommand.replace(/'/g, "'\\''");
        runShell("$HOME/.config/hypr/scripts/window-minimize.sh toggle-app '" + safeRe + "' '" + safeCmd + "'");
    }

    function minimizeActiveWindow() {
        runShell("$HOME/.config/hypr/scripts/window-minimize.sh minimize");
    }

    function restoreMinimizedWindow(addr) {
        const clean = String(addr).replace(/[^0-9a-fA-Fx]/g, "");
        if (clean) Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/window-minimize.sh", "restore", clean]);
    }

    function showDesktop() {
        closeAllPopups();
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/window-minimize.sh", "show-desktop"]);
    }

    function toggleDesktopMode() {
        const next = (desktopMode === "tiling") ? "floating" : "tiling";
        setDesktopMode(next);
    }

    function setDesktopMode(mode) {
        if (mode !== "floating" && mode !== "tiling") return;
        desktopMode = mode;
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/desktop-mode.sh", mode]);
    }

    function hyprEval(luaExpr) {
        Quickshell.execDetached(["hyprctl", "eval", luaExpr]);
    }

    function closeActiveWindow() { Hyprland.dispatch("hl.dsp.window.close()"); }
    function toggleActiveWindowFloat() { Hyprland.dispatch("hl.dsp.window.float({ action = 'toggle' })"); }
    function toggleActiveWindowMaximize() { Hyprland.dispatch("hl.dsp.window.fullscreen({ mode = 'maximized' })"); }

    // ------------------------------------------------------------------------
    // Hyprland Studio & Hardware Mutators
    // ------------------------------------------------------------------------
    function setCornerRounding(px) {
        const v = Math.max(0, Math.min(24, Math.round(px)));
        cornerRounding = v;
        Theme.customRounding = v;
        hyprEval("hl.config({ decoration = { rounding = " + v + " } })");
        persistRuntimeOverrides();
    }

    function setWindowGaps(innerGap, outerGap) {
        gapsIn = Math.max(0, Math.min(24, Math.round(innerGap)));
        gapsOut = Math.max(0, Math.min(36, Math.round(outerGap)));
        hyprEval("hl.config({ general = { gaps_in = " + gapsIn + ", gaps_out = " + gapsOut + " } })");
        persistRuntimeOverrides();
    }

    function setBorderSize(px) {
        const v = Math.max(0, Math.min(6, Math.round(px)));
        borderSize = v;
        hyprEval("hl.config({ general = { border_size = " + v + " } })");
        persistRuntimeOverrides();
    }

    function setBlurSize(px) {
        const v = Math.max(0, Math.min(16, Math.round(px)));
        blurSize = v;
        if (v === 0) {
            hyprEval("hl.config({ decoration = { blur = { enabled = false } } })");
        } else {
            hyprEval("hl.config({ decoration = { blur = { enabled = true, size = " + v + " } } })");
        }
        persistRuntimeOverrides();
    }

    function setAnimationsEnabled(on) {
        animationsEnabled = on;
        hyprEval("hl.config({ animations = { enabled = " + (on ? "true" : "false") + " } })");
        persistRuntimeOverrides();
    }

    function setAccentColors(primaryHex, brightHex) {
        Theme.accentPrimaryHex = primaryHex;
        Theme.accentBrightHex = brightHex;
        const c1 = primaryHex.replace("#", "") + "66";
        const c2 = brightHex.replace("#", "") + "66";
        hyprEval("hl.config({ general = { col = { active_border = { colors = { 'rgba(" + c1 + ")', 'rgba(" + c2 + ")' }, angle = 45 } } } })");
        persistRuntimeOverrides();
    }

    function setVolume(percent) {
        const clamped = Math.max(0, Math.min(150, Math.round(percent)));
        volumePercent = clamped;
        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", clamped + "%"]);
    }

    function toggleMute() {
        volumeMuted = !volumeMuted;
        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
    }

    function selectAudioSink(sinkId) {
        const clean = String(sinkId).replace(/[^0-9]/g, "");
        if (clean) Quickshell.execDetached(["wpctl", "set-default", clean]);
        Qt.callLater(refreshSystemStatus);
    }

    function setWifiEnabled(enabled) {
        wifiEnabled = enabled;
        wifiSsid = enabled ? "Enabling…" : "Off";
        Quickshell.execDetached(["nmcli", "radio", "wifi", enabled ? "on" : "off"]);
    }

    function setBluetoothEnabled(enabled) {
        bluetoothEnabled = enabled;
        bluetoothStatus = enabled ? "On" : "Off";
        Quickshell.execDetached(["bluetoothctl", "power", enabled ? "on" : "off"]);
    }

    function setMouseSensitivity(val) {
        const rounded = Math.round(val * 20) / 20;
        mouseSensitivity = rounded;
        hyprEval("hl.config({ input = { sensitivity = " + rounded + " } })");
        persistRuntimeOverrides();
    }

    function setTouchpadSpeed(val) {
        const rounded = Math.round(val * 20) / 20;
        touchpadSpeed = rounded;
        hyprEval("hl.config({ input = { touchpad = { scroll_factor = " + rounded + " } } })");
        persistRuntimeOverrides();
    }

    function setDarkMode(enableDark) {
        Theme.darkMode = enableDark;
        const gtkScheme = enableDark ? "prefer-dark" : "prefer-light";
        const gtkTheme = enableDark ? "Adwaita-dark" : "Adwaita";
        runShell("gsettings set org.gnome.desktop.interface color-scheme '" + gtkScheme + "' 2>/dev/null; " +
                 "gsettings set org.gnome.desktop.interface gtk-theme '" + gtkTheme + "' 2>/dev/null || true");
        setWallpaper(enableDark ? "obsidian-waves" : "arctic-slate");
        persistRuntimeOverrides();
    }

    function setWallpaper(preset) {
        const clean = String(preset).replace(/[^a-zA-Z0-9._-]/g, "");
        if (!clean) return;
        currentWallpaper = clean;
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/wallpapers/apply-wallpaper.sh", clean]);
    }

    function persistRuntimeOverrides() {
        const bgHex = Theme.darkMode ? "0x0F1116" : "0xEEF1F7";
        const blurOn = blurSize > 0 ? "true" : "false";
        const blurVal = Math.max(1, blurSize);
        const animOn = animationsEnabled ? "true" : "false";

        const content = "-- Auto-generated by Omi OS Control Center\\n" +
                        "hl.config({\\n" +
                        "    general = {\\n" +
                        "        gaps_in = " + gapsIn + ",\\n" +
                        "        gaps_out = " + gapsOut + ",\\n" +
                        "        border_size = " + borderSize + ",\\n" +
                        "    },\\n" +
                        "    decoration = {\\n" +
                        "        rounding = " + cornerRounding + ",\\n" +
                        "        blur = {\\n" +
                        "            enabled = " + blurOn + ",\\n" +
                        "            size = " + blurVal + ",\\n" +
                        "        },\\n" +
                        "    },\\n" +
                        "    animations = {\\n" +
                        "        enabled = " + animOn + ",\\n" +
                        "    },\\n" +
                        "    input = {\\n" +
                        "        sensitivity = " + mouseSensitivity + ",\\n" +
                        "        touchpad = {\\n" +
                        "            scroll_factor = " + touchpadSpeed + ",\\n" +
                        "        },\\n" +
                        "    },\\n" +
                        "    misc = {\\n" +
                        "        background_color = " + bgHex + ",\\n" +
                        "    },\\n" +
                        "})\\n";
        runShell("printf '" + content + "' > \"$HOME/.config/hypr/runtime.lua\"");
    }

    // ------------------------------------------------------------------------
    // Clipboard (Super + V) & Task Manager Processes
    // ------------------------------------------------------------------------
    Process {
        id: clipProc
        command: ["sh", "-c", "cliphist list 2>/dev/null | head -n 24"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = this.text.trim();
                if (!raw) { state.clipboardItems = []; return; }
                const lines = raw.split("\n");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line) continue;
                    const tabIdx = line.indexOf("\t");
                    out.push({
                        id: tabIdx !== -1 ? line.substring(0, tabIdx) : String(i + 1),
                        preview: tabIdx !== -1 ? line.substring(tabIdx + 1) : line
                    });
                }
                state.clipboardItems = out;
            }
        }
    }

    function refreshClipboard() { if (!clipProc.running) clipProc.running = true; }
    function activateClipboardItem(itemId) {
        const safeId = String(itemId).replace(/[^0-9]/g, "");
        if (safeId) runShell("cliphist decode " + safeId + " | wl-copy");
        closeAllPopups();
    }
    function clearClipboardHistory() {
        clipboardItems = [];
        runShell("cliphist wipe; wl-copy --clear 2>/dev/null || true");
    }

    Process {
        id: psProc
        command: ["sh", "-c", "ps -eo pid=,comm=,%cpu=,%mem= --sort=-%cpu 2>/dev/null | head -n 18"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                const list = [];
                for (let i = 0; i < lines.length; i++) {
                    const parts = lines[i].trim().split(/\s+/);
                    if (parts.length >= 4) {
                        list.push({ pid: parts[0], name: parts[1], cpu: parts[2] + "%", mem: parts[3] + "%" });
                    }
                }
                state.topProcesses = list;
            }
        }
    }

    function refreshProcesses() { if (!psProc.running) psProc.running = true; }
    function endProcess(pid) {
        const cleanPid = String(pid).replace(/[^0-9]/g, "");
        if (cleanPid) {
            runShell("kill -15 " + cleanPid + " 2>/dev/null || true");
            Qt.callLater(refreshProcesses);
        }
    }

    // ------------------------------------------------------------------------
    // Live Pollers: Active Window + /sys/class/hwmon + /proc/meminfo + df
    // ------------------------------------------------------------------------
    Process {
        id: activeWinProc
        command: ["sh", "-c",
            "WIN=$(hyprctl -j activewindow 2>/dev/null || echo '{}'); " +
            "CLIENTS=$(hyprctl -j clients 2>/dev/null | jq -c '[.[] | {address, title, class, ws: .workspace.name}]' 2>/dev/null || echo '[]'); " +
            "MODE=$(cat \"$HOME/.config/hypr/.desktop-mode\" 2>/dev/null || echo 'floating'); " +
            "printf '%s\\n%s\\n%s\\n' \"$WIN\" \"$CLIENTS\" \"$MODE\""
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length >= 1 && lines[0].charAt(0) === "{") {
                    try {
                        const w = JSON.parse(lines[0]);
                        if (w && w.address) {
                            state.hasActiveWindow = true;
                            state.activeWindowTitle = w.title || w.class || "Window";
                            state.activeWindowClass = w.class || "";
                            state.activeWindowFloating = !!w.floating;
                        } else {
                            state.hasActiveWindow = false;
                            state.activeWindowTitle = "Omi OS Desktop";
                            state.activeWindowClass = "";
                            state.activeWindowFloating = false;
                        }
                    } catch (e) {}
                }
                if (lines.length >= 2 && lines[1].charAt(0) === "[") {
                    try {
                        const arr = JSON.parse(lines[1]);
                        const runMap = {}, minMap = {}, minList = [];
                        for (let i = 0; i < arr.length; i++) {
                            const c = arr[i];
                            if (!c || !c.class) continue;
                            const lc = c.class.toLowerCase();
                            runMap[lc] = true;
                            if (c.ws === "special:minimized") {
                                minMap[lc] = true;
                                minList.push({ address: c.address, title: c.title || c.class, className: c.class });
                            }
                        }
                        state.runningClasses = runMap;
                        state.minimizedClasses = minMap;
                        state.minimizedWindows = minList;
                    } catch (e) {}
                }
                if (lines.length >= 3) {
                    const m = lines[2].trim();
                    if (m === "floating" || m === "tiling") state.desktopMode = m;
                }
            }
        }
    }

    property int _prevCpuTotal: 0
    property int _prevCpuIdle: 0

    Process {
        id: metricsProc
        command: ["sh", "-c",
            "CPU_RAW=$(awk '/^cpu / {idle=$5+$6; total=$2+$3+$4+$5+$6+$7+$8; printf \"%d|%d\", idle, total}' /proc/stat 2>/dev/null || echo '0|0'); " +
            "MEM=$(awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END {u=t-a; if(t>0) printf \"%d|%.1f|%.1f|%.1f / %.1f GiB\", (u*100)/t, u/1048576, t/1048576, u/1048576, t/1048576; else print \"0|--|--|-- / -- GiB\"}' /proc/meminfo 2>/dev/null); " +
            "CPU_T=$(for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null || true); case \"$n\" in k10temp|coretemp|zenpower|cpu_thermal|acpitz) awk '{printf \"%d\", $1/1000}' \"$h/temp1_input\" 2>/dev/null && break;; esac; done); " +
            "GPU_T=$(for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null || true); case \"$n\" in amdgpu|nouveau|i915|xe) awk '{printf \"%d\", $1/1000}' \"$h/temp1_input\" 2>/dev/null && break;; esac; done); " +
            "NV_ACTIVE=$(grep -l '^active$' /sys/bus/pci/devices/*/power/runtime_status 2>/dev/null | head -n1 || true); " +
            "[ -z \"$GPU_T\" ] && [ -n \"$NV_ACTIVE\" ] && command -v nvidia-smi >/dev/null 2>&1 && GPU_T=$(timeout 1 nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); " +
            "GPU_U=$(cat /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -n1); " +
            "[ -z \"$GPU_U\" ] && [ -n \"$NV_ACTIVE\" ] && command -v nvidia-smi >/dev/null 2>&1 && GPU_U=$(timeout 1 nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1); " +
            "BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1 || true); " +
            "DISK_G=$(df -BG / 2>/dev/null | awk 'NR==2 {gsub(/G/,\"\",$2); print $2}'); " +
            "VOL=$(timeout 1 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo 'Volume: 0.68'); " +
            "WIFI_STATE=$(timeout 1 nmcli -t -f WIFI g 2>/dev/null || echo 'enabled'); " +
            "WIFI_SSID=$(timeout 1 nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '/^yes:/ {print $2; exit}'); " +
            "BT_STATE=$(timeout 1 bluetoothctl show </dev/null 2>/dev/null | awk '/Powered:/ {print $2; exit}'); " +
            "SINKS=$(timeout 1 wpctl status 2>/dev/null | awk '/Sinks:/,/Sources:/ {if ($0 ~ /[0-9]+\\./) {gsub(/│|├|└|─/, \"\"); print}}' | head -n 5 | tr '\\n' ';'); " +
            "printf '%s\\n%s\\n%s|%s|%s|%s|%s\\n%s\\n%s|%s\\n%s\\n%s\\n' \"$CPU_RAW\" \"$MEM\" \"${CPU_T:-0}\" \"${GPU_T:-0}\" \"${GPU_U:-0}\" \"${DISK_G:---}\" \"${BAT:-NONE}\" \"$VOL\" \"$WIFI_STATE\" \"$WIFI_SSID\" \"$BT_STATE\" \"$SINKS\""
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length >= 1) {
                    const cp = lines[0].split("|");
                    if (cp.length === 2) {
                        const idle = parseInt(cp[0]), total = parseInt(cp[1]);
                        if (!isNaN(idle) && !isNaN(total) && state._prevCpuTotal > 0 && total > state._prevCpuTotal) {
                            const dTotal = total - state._prevCpuTotal, dIdle = idle - state._prevCpuIdle;
                            state.cpuPercent = Math.max(1, Math.min(100, Math.round(((dTotal - dIdle) * 100) / dTotal)));
                        }
                        state._prevCpuIdle = idle;
                        state._prevCpuTotal = total;
                    }
                }
                if (lines.length >= 2) {
                    const mParts = lines[1].split("|");
                    const mp = parseInt(mParts[0]);
                    if (!isNaN(mp)) state.ramPercent = mp;
                    if (mParts.length > 1 && mParts[1]) state.ramUsedGiB = mParts[1];
                    if (mParts.length > 2 && mParts[2]) state.ramTotalGiB = mParts[2];
                    if (mParts.length > 3 && mParts[3]) state.ramLabel = mParts[3];
                }
                if (lines.length >= 3) {
                    const hw = lines[2].split("|");
                    const ct = parseInt(hw[0]), gt = parseInt(hw[1]), gu = parseInt(hw[2]);
                    if (!isNaN(ct) && ct > 0) state.cpuTempC = ct;
                    if (!isNaN(gt) && gt > 0) state.gpuTempC = gt;
                    if (!isNaN(gu) && gu >= 0) state.gpuUsagePercent = gu;
                    if (hw.length > 3 && hw[3]) state.storageTotalGiB = hw[3];
                    if (hw.length > 4 && hw[4] !== "NONE") {
                        const bp = parseInt(hw[4]);
                        if (!isNaN(bp)) { state.hasBattery = true; state.batteryPercent = bp; }
                    } else {
                        state.hasBattery = false;
                    }
                }
                if (lines.length >= 4) {
                    const vLine = lines[3];
                    state.volumeMuted = vLine.indexOf("MUTED") !== -1;
                    const match = vLine.match(/([0-9]+\.[0-9]+)/);
                    if (match) state.volumePercent = Math.round(parseFloat(match[1]) * 100);
                }
                if (lines.length >= 5) {
                    const wParts = lines[4].split("|");
                    state.wifiEnabled = wParts[0].indexOf("enabled") !== -1;
                    state.wifiSsid = state.wifiEnabled ? (wParts[1] || "Wi-Fi On") : "Off";
                }
                if (lines.length >= 6) {
                    const bt = (lines[5] || "").trim();
                    if (bt.length > 0) {
                        state.bluetoothEnabled = (bt === "yes");
                        state.bluetoothStatus = state.bluetoothEnabled ? "On" : "Off";
                    }
                }
                if (lines.length >= 7) {
                    const rawSinks = (lines[6] || "").split(";");
                    const parsed = [];
                    for (let i = 0; i < rawSinks.length; i++) {
                        const s = rawSinks[i].trim();
                        if (!s) continue;
                        const active = s.indexOf("*") !== -1;
                        const cleaned = s.replace("*", "").trim();
                        const m = cleaned.match(/^([0-9]+)\.\s+(.+?)(\s+\[vol:.*)?$/);
                        if (m) parsed.push({ id: m[1], name: m[2].trim(), active: active });
                    }
                    if (parsed.length > 0) state.audioSinks = parsed;
                }
            }
        }
    }

    function refreshSystemStatus() { if (!metricsProc.running) metricsProc.running = true; }

    // Event-driven active window sync on Hyprland workspace/window events (zero 450ms fork storm!)
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event ? event.name : "";
            if (n === "activewindow" || n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "workspace") {
                if (!activeWinProc.running) activeWinProc.running = true;
            }
        }
    }

    // Lightweight 15s clock + battery background sync
    Timer {
        interval: 15000; running: true; repeat: true
        onTriggered: {
            const now = new Date();
            state.timeString = Qt.formatDateTime(now, "HH:mm");
            state.dateString = Qt.formatDateTime(now, "ddd, MMM d");
            state.fullDateHeader = Qt.formatDateTime(now, "dddd, MMMM d, yyyy");
            state.refreshSystemStatus();
        }
    }

    // High-frequency hardware telemetry ONLY while Dashboard or Task Manager is open
    Timer {
        interval: 3000
        running: state.controlCenterOpen || state.taskManagerOpen
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            state.refreshSystemStatus();
            if (state.taskManagerOpen) state.refreshProcesses();
        }
    }
}

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Action-Searchable Spotlight Launcher (Launcher.qml)
// Fuzzy-searches BOTH installed Freedesktop .desktop applications AND built-in
// Omi OS system actions ("screenshot", "record screen", "update system",
// "reset layout", "display settings", "bluetooth", "snapshot", etc.).
// ============================================================================
PanelWindow {
    id: launcherWin
    visible: ShellState.launcherOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-launcher"
    WlrLayershell.keyboardFocus: ShellState.launcherOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(5 / 255, 7 / 255, 11 / 255, 0.44)

    property string query: ""
    property int selectedIndex: 0

    // Built-in Action-Searchable System Commands
    readonly property var systemActions: [
        { name: "Safe System Update",             comment: "Check Arch News RSS, snapshot Btrfs & update packages (omi-update)", keywords: "update system upgrade pacman yay arch news", glyph: "ó°š°", badge: "Safety", act: "update" },
        { name: "Take Annotated Screenshot",      comment: "Capture region & draw/annotate in Satty (Super + Shift + S)",        keywords: "screenshot snip capture print satty image", glyph: "ó°„€", badge: "Action", act: "screenshot" },
        { name: "Record Screen (Start / Stop)",   comment: "Capture MP4 screen recording to ~/Videos (wf-recorder)",             keywords: "record screen video capture wf-recorder",   glyph: "ó°•§", badge: "Action", act: "record" },
        { name: "Reset Desktop Layout & Config",  comment: "Back up ~/.config and restore pristine Omi OS defaults",             keywords: "reset layout config ui restore broken fix", glyph: "ó°¦›", badge: "Safety", act: "reset-ui" },
        { name: "Create Manual Btrfs Snapshot",   comment: "Save an instant bootable GRUB recovery snapshot",                    keywords: "snapshot backup btrfs rollback grub",       glyph: "ó°¯", badge: "Safety", act: "snapshot" },
        { name: "Display & Monitor Settings",     comment: "Arrange monitors, resolutions & scaling visually (nwg-displays)",    keywords: "display settings monitor screen scale resolution", glyph: "ó°¹", badge: "Action", act: "displays" },
        { name: "Bluetooth Devices",              comment: "Pair headphones, controllers, mice & keyboards",                     keywords: "bluetooth pair headphones audio blueman",   glyph: "ó°‚¯", badge: "Action", cmd: "blueman-manager" },
        { name: "Wi-Fi & Network Settings",       comment: "Connect to Wi-Fi, Ethernet, or VPN",                                 keywords: "wifi network internet vpn ethernet",        glyph: "ó°¤¨", badge: "Action", cmd: "nm-connection-editor" },
        { name: "Software Store (Install Apps)",  comment: "Browse & install Arch, AUR, and Flatpak apps visually (bauh)",       keywords: "store apps install software bauh flatpak",  glyph: "ó°–", badge: "App",    act: "store" },
        { name: "Switch Floating / Tiling Mode",  comment: "Toggle Hybrid Floating Mode <-> Hyprland Auto-Tiling",               keywords: "floating tiling mode hybrid windows layout",glyph: "ó°–²", badge: "Mode",   act: "mode" },
        { name: "Clipboard History",              comment: "Browse & restore recent copied items (Super + V)",                   keywords: "clipboard copy paste history cliphist",     glyph: "ó°…", badge: "Action", act: "clipboard" },
        { name: "Sync & Repair Omi OS",           comment: "1-click pull latest Omi OS fixes from GitHub & reload UI",           keywords: "sync repair fix update omi github reload",             glyph: "↻", badge: "System", act: "sync" },
        { name: "First-Boot Welcome Wizard",      comment: "Re-open guided setup, starter app bundles & 30-sec tour",            keywords: "welcome wizard onboarding setup tour",      glyph: "Auto", badge: "Guide", act: "welcome" },
        { name: "Keybind & Mouse Cheat Sheet",    comment: "View Omi OS shortcuts at a glance (Super + ?)",                      keywords: "cheat sheet keybinds shortcuts help",       glyph: "?",  badge: "Guide",  act: "cheatsheet" }
    ]

    readonly property var fallbackApps: [
        { name: "Kitty Terminal",   comment: "Acrylic terminal with Zsh Plain-English Error Helper", glyph: "ó°†", badge: "App", cmd: "kitty" },
        { name: "Dolphin Files",    comment: "KDE file manager for folders, drives & trash (Super + E)", glyph: "ó°‰‹", badge: "App", cmd: "dolphin" },
        { name: "Mozilla Firefox",  comment: "Fast Wayland web browser",                             glyph: "ó°ˆ¹", badge: "App", cmd: "firefox" },
        { name: "Audio Mixer",      comment: "PipeWire volume & output devices (pavucontrol)",       glyph: "ó°•¾", badge: "App", cmd: "pavucontrol" }
    ]

    property var filteredItems: []

    // Lightweight subsequence + substring fuzzy scorer
    function fuzzyScore(needle, haystack) {
        if (!needle) return 1;
        const n = needle.toLowerCase();
        const h = (haystack || "").toLowerCase();
        if (h.indexOf(n) === 0) return 100;
        if (h.indexOf(n) !== -1) return 75;

        let ni = 0, score = 0;
        for (let hi = 0; hi < h.length && ni < n.length; hi++) {
            if (h[hi] === n[ni]) { ni++; score += 3; }
        }
        return ni === n.length ? score : 0;
    }

    function rebuildResults() {
        const q = query.trim();
        const scored = [];

        // 1. Score System Actions first so "screenshot", "update system", "reset layout" rank #1
        for (let a = 0; a < systemActions.length; a++) {
            const act = systemActions[a];
            const s = Math.max(
                fuzzyScore(q, act.name) + 10,
                fuzzyScore(q, act.keywords),
                fuzzyScore(q, act.comment)
            );
            if (q === "" ? a < 5 : s > 10) {
                scored.push({
                    score: s,
                    isDesktopEntry: false,
                    name: act.name,
                    comment: act.comment,
                    glyph: act.glyph === "Auto" ? "â˜…" : act.glyph,
                    badge: act.badge,
                    act: act.act || "",
                    cmd: act.cmd || ""
                });
            }
        }

        // 2. Score installed Freedesktop .desktop applications
        const sysApps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        if (sysApps && sysApps.length > 0) {
            for (let i = 0; i < sysApps.length; i++) {
                const entry = sysApps[i];
                if (!entry || !entry.name) continue;
                const s = Math.max(
                    fuzzyScore(q, entry.name),
                    fuzzyScore(q, entry.genericName || ""),
                    fuzzyScore(q, entry.comment || "")
                );
                if (q === "" ? scored.length < 12 : s > 0) {
                    scored.push({
                        score: s,
                        isDesktopEntry: true,
                        entryRef: entry,
                        name: entry.name,
                        comment: entry.comment || entry.genericName || "Application",
                        glyph: "ó°€»",
                        badge: "App"
                    });
                }
                if (scored.length >= 30) break;
            }
        } else {
            for (let f = 0; f < fallbackApps.length; f++) {
                const fb = fallbackApps[f];
                const s = Math.max(fuzzyScore(q, fb.name), fuzzyScore(q, fb.comment));
                if (q === "" || s > 0) {
                    scored.push({
                        score: s,
                        isDesktopEntry: false,
                        name: fb.name,
                        comment: fb.comment,
                        glyph: fb.glyph,
                        badge: fb.badge,
                        cmd: fb.cmd
                    });
                }
            }
        }

        if (q !== "") {
            scored.sort((x, y) => y.score - x.score);
        }
        filteredItems = scored.slice(0, 20);
        selectedIndex = 0;
    }

    function executeItem(idx) {
        if (idx < 0 || idx >= filteredItems.length) return;
        const it = filteredItems[idx];
        ShellState.closeAllPopups();

        if (it.act === "update") ShellState.runSafeSystemUpdate();
        else if (it.act === "screenshot") ShellState.takeAnnotatedScreenshot();
        else if (it.act === "record") ShellState.toggleScreenRecording();
        else if (it.act === "reset-ui") ShellState.resetDesktopConfig();
        else if (it.act === "snapshot") ShellState.createManualSnapshot();
        else if (it.act === "displays") ShellState.openDisplayArrangement();
        else if (it.act === "store") ShellState.openSoftwareStore();
        else if (it.act === "sync") ShellState.syncOmiOs();
        else if (it.act === "mode") ShellState.toggleDesktopMode();
        else if (it.act === "clipboard") ShellState.toggleClipboard();
        else if (it.act === "welcome") ShellState.openWelcomeWizard();
        else if (it.act === "cheatsheet") ShellState.toggleCheatSheet();
        else if (it.isDesktopEntry && it.entryRef) it.entryRef.execute();
        else if (it.cmd) ShellState.runShell(it.cmd);
    }

    onVisibleChanged: {
        if (visible) {
            query = "";
            searchField.text = "";
            rebuildResults();
            searchField.forceActiveFocus();
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closeAllPopups()
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(82, parent.height * 0.14)
        width: 590
        height: 496
        radius: 14
        color: Qt.rgba(24 / 255, 27 / 255, 34 / 255, 0.88)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors { fill: parent; margins: 18 }
            spacing: 12

            // Search Bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: 10
                color: Theme.base
                border.width: 1
                border.color: searchField.activeFocus ? Theme.accentBright : Theme.borderGlass

                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 10

                    Text { text: "ó°‰"; font.family: Theme.monoFont; font.pixelSize: 16; color: Theme.accentBright }

                    Item {
                        Layout.fillWidth: true; Layout.fillHeight: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchField.text.length === 0
                            text: "Search apps or actions (screenshot, update system, reset layout, bluetooth)â€¦"
                            font.family: Theme.fontFamily; font.pixelSize: 13
                            color: Theme.textMuted
                        }

                        TextInput {
                            id: searchField
                            anchors.fill: parent
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontFamily; font.pixelSize: 14
                            color: Theme.textPrimary
                            selectionColor: Theme.accent
                            selectedTextColor: "#FFFFFF"
                            clip: true

                            onTextChanged: {
                                launcherWin.query = text;
                                launcherWin.rebuildResults();
                            }

                            Keys.onEscapePressed: ShellState.closeAllPopups()
                            Keys.onDownPressed: {
                                if (launcherWin.filteredItems.length > 0) {
                                    launcherWin.selectedIndex = (launcherWin.selectedIndex + 1) % launcherWin.filteredItems.length;
                                    resList.positionViewAtIndex(launcherWin.selectedIndex, ListView.Contain);
                                }
                            }
                            Keys.onUpPressed: {
                                if (launcherWin.filteredItems.length > 0) {
                                    launcherWin.selectedIndex = (launcherWin.selectedIndex - 1 + launcherWin.filteredItems.length) % launcherWin.filteredItems.length;
                                    resList.positionViewAtIndex(launcherWin.selectedIndex, ListView.Contain);
                                }
                            }
                            Keys.onReturnPressed: launcherWin.executeItem(launcherWin.selectedIndex)
                            Keys.onEnterPressed: launcherWin.executeItem(launcherWin.selectedIndex)
                        }
                    }
                }
            }

            // Results ListView
            ListView {
                id: resList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 5
                model: launcherWin.filteredItems

                delegate: Rectangle {
                    id: rowDel
                    required property var modelData
                    required property int index
                    readonly property bool activeRow: index === launcherWin.selectedIndex

                    width: resList.width
                    height: 52
                    radius: 10
                    color: activeRow ? Theme.accent : (itemMouse.containsMouse ? Theme.pillHover : "transparent")

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 12

                        Rectangle {
                            width: 34; height: 34; radius: 8
                            color: rowDel.activeRow ? Qt.rgba(1, 1, 1, 0.18) : Theme.pillSurface
                            Text {
                                anchors.centerIn: parent
                                text: rowDel.modelData.glyph || "ó°€»"
                                font.family: Theme.monoFont; font.pixelSize: 15
                                color: rowDel.activeRow ? "#FFFFFF" : Theme.accentBright
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text {
                                Layout.fillWidth: true; elide: Text.ElideRight
                                text: rowDel.modelData.name
                                font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold
                                color: rowDel.activeRow ? "#FFFFFF" : Theme.textPrimary
                            }
                            Text {
                                Layout.fillWidth: true; elide: Text.ElideRight
                                text: rowDel.modelData.comment
                                font.family: Theme.fontFamily; font.pixelSize: 11
                                color: rowDel.activeRow ? Qt.rgba(1, 1, 1, 0.82) : Theme.textSecondary
                            }
                        }

                        Rectangle {
                            implicitHeight: 20
                            implicitWidth: bTxt.implicitWidth + 12
                            radius: 5
                            color: rowDel.activeRow ? Qt.rgba(0, 0, 0, 0.25) : Theme.pillSurface
                            Text {
                                id: bTxt
                                anchors.centerIn: parent
                                text: rowDel.modelData.badge || "App"
                                font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold
                                color: rowDel.activeRow ? "#FFFFFF" : Theme.accentBright
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: launcherWin.selectedIndex = rowDel.index
                        onClicked: launcherWin.executeItem(rowDel.index)
                    }
                }
            }
        }
    }
}

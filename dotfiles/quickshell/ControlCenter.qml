import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS — Centered Dropdown Control Center & Safety Hub (ControlCenter.qml)
// Features:
//   - Live /sys/class/hwmon & /proc/meminfo Circular Radial Telemetry Gauges
//   - Live Floating vs. Auto-Tiling Default Mode Toggle (reloads via hyprctl)
//   - Dedicated "System & Safety" Section:
//       * Safe System Update (omi-update)
//       * Create Manual Snapshot (snapper)
//       * Reset Desktop Config (omi-reset-ui)
//       * Display Arrangement (nwg-displays)
// ============================================================================
PanelWindow {
    id: dashWin
    visible: ShellState.controlCenterOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-dashboard"
    WlrLayershell.keyboardFocus: ShellState.controlCenterOpen
                                 ? WlrKeyboardFocus.OnDemand
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    property bool nightLightOn: false
    property bool collapsed: false
    property int brightnessPct: 100
    readonly property var player: (Mpris.players && Mpris.players.values && Mpris.players.values.length > 0)
                                  ? Mpris.players.values[0] : null

    onVisibleChanged: {
        if (visible) brightnessReadProc.running = true;
    }

    Process {
        id: brightnessReadProc
        command: ["sh", "-c", "\"$HOME/.config/hypr/scripts/brightness.sh\" get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const val = parseInt(this.text.trim(), 10);
                if (!isNaN(val) && val >= 10 && val <= 100) {
                    dashWin.brightnessPct = val;
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closeAllPopups()
    }

    Rectangle {
        id: dashCard
        anchors {
            top: parent.top
            topMargin: 46
            horizontalCenter: parent.horizontalCenter
        }
        width: 496
        height: dashCol.implicitHeight + 28
        radius: 14
        color: Qt.rgba(24 / 255, 27 / 255, 34 / 255, 0.86)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: dashCol
            anchors { fill: parent; margins: 14 }
            spacing: 12

            // ================================================================
            // Underline Tab Strip: Dashboard | System & Safety | Studio & Audio
            // ================================================================
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 32
                color: "transparent"

                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 1; color: Qt.rgba(1, 1, 1, 0.09)
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    Repeater {
                        model: ["Dashboard", "System & Safety", "Studio & Audio"]

                        Item {
                            id: tabSlot
                            required property string modelData
                            required property int index
                            readonly property bool selected: ShellState.controlCenterTab === index

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.centerIn: parent
                                text: tabSlot.modelData
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: tabSlot.selected ? Font.DemiBold : Font.Medium
                                color: tabSlot.selected ? Theme.accentBright : Theme.textSecondary
                            }

                            Rectangle {
                                visible: tabSlot.selected
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 2
                                color: Theme.accent
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { dashWin.collapsed = false; ShellState.controlCenterTab = tabSlot.index; }
                            }
                        }
                    }

                    RowLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.rightMargin: 2
                        spacing: 4

                        Rectangle {
                            width: 22; height: 22; radius: 6
                            color: Qt.rgba(1, 1, 1, 0.05)
                            Text { anchors.centerIn: parent; text: dashWin.collapsed ? "⌄" : "—"; font.pixelSize: 11; color: Theme.textSecondary }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dashWin.collapsed = !dashWin.collapsed }
                        }

                        Rectangle {
                            width: 22; height: 22; radius: 6
                            color: closeDashMouse.containsMouse ? "#E05C5C" : Qt.rgba(1, 1, 1, 0.05)
                            Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 11; color: closeDashMouse.containsMouse ? "#FFFFFF" : Theme.textSecondary }
                            MouseArea { id: closeDashMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAllPopups() }
                        }
                    }
                }
            }

            // ================================================================
            // TAB 0: DASHBOARD (Toggles, Sliders, Live hwmon Gauges, Quick Safety)
            // ================================================================
            ColumnLayout {
                visible: ShellState.controlCenterTab === 0 && !dashWin.collapsed
                Layout.fillWidth: true
                spacing: 11

                // Row 1: 4 Quick Toggles (including live Floating vs Auto-Tile Mode)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { label: "Wi-Fi",         icon: "󰤨", active: ShellState.wifiEnabled,               act: "wifi"  },
                            { label: "Bluetooth",     icon: "󰂯", active: ShellState.bluetoothEnabled,          act: "bt"    },
                            { label: "Night Light",   icon: "󰖔", active: dashWin.nightLightOn,                 act: "night" },
                            { label: ShellState.desktopMode === "floating" ? "Floating Mode" : "Auto-Tile",
                              icon: "󰖲", active: ShellState.desktopMode === "floating", act: "float" }
                        ]

                        Rectangle {
                            id: qPill
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 33
                            radius: 8
                            color: modelData.active
                                   ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.18)
                                   : Qt.rgba(37 / 255, 42 / 255, 52 / 255, 0.85)
                            border.width: 1
                            border.color: modelData.active
                                          ? Qt.rgba(234 / 255, 105 / 255, 68 / 255, 0.48)
                                          : Qt.rgba(1, 1, 1, 0.09)

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 5
                                Text { text: qPill.modelData.icon; font.family: Theme.monoFont; font.pixelSize: 12; color: "#ECEFF5" }
                                Text { text: qPill.modelData.label; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.Medium; color: "#ECEFF5" }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const a = qPill.modelData.act;
                                    if (a === "wifi") ShellState.setWifiEnabled(!ShellState.wifiEnabled);
                                    else if (a === "bt") ShellState.setBluetoothEnabled(!ShellState.bluetoothEnabled);
                                    else if (a === "night") {
                                        dashWin.nightLightOn = !dashWin.nightLightOn;
                                        ShellState.runShell(dashWin.nightLightOn
                                            ? "hyprctl hyprsunset temperature 4200 || (setsid -f hyprsunset -t 4200 </dev/null >/dev/null 2>&1)"
                                            : "hyprctl hyprsunset identity || true");
                                    } else if (a === "float") ShellState.toggleDesktopMode();
                                }
                            }
                        }
                    }
                }

                // Row 2: Dual Recessed Sliders (Volume & Brightness)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 36; radius: 9
                        color: Qt.rgba(14 / 255, 16 / 255, 21 / 255, 0.62)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10
                            Text { text: "󰕾"; font.family: Theme.monoFont; font.pixelSize: 14; color: Theme.textSecondary }
                            Item {
                                Layout.fillWidth: true; implicitHeight: 16
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 3.5; radius: 2; color: Qt.rgba(1, 1, 1, 0.16)
                                    Rectangle { id: dVolFill; width: parent.width * Math.min(1.0, ShellState.volumePercent / 100.0); height: parent.height; radius: 2; color: Theme.accent }
                                }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; x: Math.max(0, Math.min(parent.width - 11, dVolFill.width - 5.5)); width: 11; height: 11; radius: 5.5; color: Theme.accentBright }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onPressed: mouse => ShellState.setVolume(Math.round((mouse.x / width) * 100))
                                    onPositionChanged: mouse => { if (pressed) ShellState.setVolume(Math.round((mouse.x / width) * 100)); }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 36; radius: 9
                        color: Qt.rgba(14 / 255, 16 / 255, 21 / 255, 0.62)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10
                            Text { text: "󰃠"; font.family: Theme.monoFont; font.pixelSize: 14; color: Theme.textSecondary }
                            Item {
                                Layout.fillWidth: true; implicitHeight: 16
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width; height: 3.5; radius: 2; color: Qt.rgba(1, 1, 1, 0.16)
                                    Rectangle { id: dBrtFill; width: parent.width * (dashWin.brightnessPct / 100.0); height: parent.height; radius: 2; color: Theme.accent }
                                }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; x: Math.max(0, Math.min(parent.width - 11, dBrtFill.width - 5.5)); width: 11; height: 11; radius: 5.5; color: Theme.accentBright }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    function setB(mx) {
                                        const pct = Math.max(10, Math.min(100, Math.round((mx / width) * 100)));
                                        if (pct === dashWin.brightnessPct) return;
                                        dashWin.brightnessPct = pct;
                                        ShellState.runShell("\"$HOME/.config/hypr/scripts/brightness.sh\" set " + pct);
                                    }
                                    onPressed: mouse => setB(mouse.x)
                                    onPositionChanged: mouse => { if (pressed) setB(mouse.x); }
                                }
                            }
                        }
                    }
                }

                // Row 3: 3 Circular Radial Telemetry Gauges (Live /sys/class/hwmon & /proc/meminfo)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Repeater {
                        model: [
                            { val: ShellState.gpuTempC + "°C",       sub: "GPU temp", foot: ShellState.gpuUsagePercent + "% Usage",     ratio: Math.min(0.95, Math.max(0.18, ShellState.gpuTempC / 95.0)) },
                            { val: ShellState.cpuTempC + "°C",       sub: "CPU temp", foot: ShellState.cpuPercent + "% Usage",          ratio: Math.min(0.95, Math.max(0.20, ShellState.cpuTempC / 95.0)) },
                            { val: ShellState.ramUsedGiB + " GiB",   sub: "Memory",   foot: "of " + ShellState.ramTotalGiB + " GiB RAM",ratio: Math.min(0.95, Math.max(0.10, ShellState.ramPercent / 100.0)) }
                        ]

                        Rectangle {
                            id: gCard
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 144
                            radius: 11
                            color: Qt.rgba(31 / 255, 35 / 255, 44 / 255, 0.72)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.09)

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    width: 92; height: 92

                                    Canvas {
                                        anchors.fill: parent
                                        property real progress: gCard.modelData.ratio
                                        onProgressChanged: requestPaint()
                                        onPaint: {
                                            const ctx = getContext("2d");
                                            ctx.clearRect(0, 0, width, height);
                                            ctx.lineWidth = 7;
                                            ctx.lineCap = "round";
                                            ctx.strokeStyle = "rgba(255,255,255,0.09)";
                                            ctx.beginPath(); ctx.arc(46, 46, 37, 0, Math.PI * 2); ctx.stroke();
                                            ctx.strokeStyle = "#E05A36";
                                            ctx.beginPath(); ctx.arc(46, 46, 37, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * progress); ctx.stroke();
                                        }
                                    }

                                    ColumnLayout {
                                        anchors.centerIn: parent; spacing: 1
                                        Text { Layout.alignment: Qt.AlignHCenter; text: gCard.modelData.val; font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold; color: "#FFFFFF" }
                                        Text { Layout.alignment: Qt.AlignHCenter; text: gCard.modelData.sub; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.textSecondary }
                                    }
                                }

                                Text { Layout.alignment: Qt.AlignHCenter; text: gCard.modelData.foot; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.textSecondary }
                            }
                        }
                    }
                }
            }

            // ================================================================
            // TAB 1: SYSTEM & SAFETY (Update, Btrfs Snapshot, Reset UI, Displays)
            // ================================================================
            ColumnLayout {
                visible: ShellState.controlCenterTab === 1 && !dashWin.collapsed
                Layout.fillWidth: true
                spacing: 9

                // Floating vs. Tiling Default Mode Switcher Banner
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 46; radius: 10
                    color: Qt.rgba(31 / 255, 35 / 255, 44 / 255, 0.72)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 8 }
                        Text {
                            text: "Default Window Layout"
                            font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                            color: Theme.textPrimary; Layout.fillWidth: true
                        }
                        Rectangle {
                            implicitWidth: 112; implicitHeight: 30; radius: 7
                            color: ShellState.desktopMode === "floating" ? Theme.accent : Qt.rgba(1, 1, 1, 0.06)
                            Text { anchors.centerIn: parent; text: "Hybrid Floating"; font.pixelSize: 11; font.weight: Font.DemiBold; color: "#FFFFFF" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setDesktopMode("floating") }
                        }
                        Rectangle {
                            implicitWidth: 96; implicitHeight: 30; radius: 7
                            color: ShellState.desktopMode === "tiling" ? Theme.accent : Qt.rgba(1, 1, 1, 0.06)
                            Text { anchors.centerIn: parent; text: "Auto-Tiling"; font.pixelSize: 11; font.weight: Font.DemiBold; color: "#FFFFFF" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setDesktopMode("tiling") }
                        }
                    }
                }

                // 2x2 Safety & Hardware Action Grid
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    rowSpacing: 9
                    columnSpacing: 9

                    Repeater {
                        model: [
                            { icon: "󰚰", title: "Safe System Update",    sub: "Checks Arch News + Btrfs guard", act: "update"   },
                            { icon: "󰁯", title: "Create Manual Snapshot",sub: "Add GRUB Btrfs recovery point",   act: "snapshot" },
                            { icon: "󰦛", title: "Reset Desktop Config",  sub: "Backup & restore pristine UI",    act: "reset"    },
                            { icon: "󰍹", title: "Display Arrangement",   sub: "Configure monitors (nwg-displays)",act: "displays"}
                        ]

                        Rectangle {
                            id: safeBtn
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 62
                            radius: 10
                            color: safeMouse.containsMouse
                                   ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.18)
                                   : Qt.rgba(31 / 255, 35 / 255, 44 / 255, 0.78)
                            border.width: 1
                            border.color: safeMouse.containsMouse ? Theme.accentBright : Qt.rgba(1, 1, 1, 0.09)

                            RowLayout {
                                anchors { fill: parent; margins: 11 }
                                spacing: 10

                                Text {
                                    text: safeBtn.modelData.icon
                                    font.family: Theme.monoFont; font.pixelSize: 18
                                    color: Theme.accentBright
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: safeBtn.modelData.title; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary }
                                    Text { Layout.fillWidth: true; elide: Text.ElideRight; text: safeBtn.modelData.sub; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.textSecondary }
                                }
                            }

                            MouseArea {
                                id: safeMouse
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const a = safeBtn.modelData.act;
                                    if (a === "update") ShellState.runSafeSystemUpdate();
                                    else if (a === "snapshot") ShellState.createManualSnapshot();
                                    else if (a === "reset") ShellState.resetDesktopConfig();
                                    else if (a === "displays") ShellState.openDisplayArrangement();
                                }
                            }
                        }
                    }
                }

                // Quick App Store + Welcome Wizard Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9

                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 8
                        color: Qt.rgba(37 / 255, 42 / 255, 52 / 255, 0.85)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
                        Text { anchors.centerIn: parent; text: "App Store (Discover)"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openSoftwareStore() }
                    }

                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 8
                        color: Qt.rgba(37 / 255, 42 / 255, 52 / 255, 0.85)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
                        Text { anchors.centerIn: parent; text: "Sync & Repair Omi OS"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.syncOmiOs() }
                    }
                }
            }

            // ================================================================
            // TAB 2: STUDIO & AUDIO OUTPUTS
            // ================================================================
            ColumnLayout {
                visible: ShellState.controlCenterTab === 2 && !dashWin.collapsed
                Layout.fillWidth: true
                spacing: 9

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Corner Roundness"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary; Layout.fillWidth: true }
                    Text { text: ShellState.cornerRounding + " px"; font.family: Theme.monoFont; font.pixelSize: 11; color: Theme.textPrimary }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.14)
                    Rectangle { width: parent.width * (ShellState.cornerRounding / 22.0); height: parent.height; radius: 3; color: Theme.accent }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => ShellState.setCornerRounding((mouse.x / width) * 22)
                        onPositionChanged: mouse => { if (pressed) ShellState.setCornerRounding((mouse.x / width) * 22); }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Window Gaps"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary; Layout.fillWidth: true }
                    Text { text: ShellState.gapsIn + " / " + ShellState.gapsOut + " px"; font.family: Theme.monoFont; font.pixelSize: 11; color: Theme.textPrimary }
                }
                Rectangle {
                    Layout.fillWidth: true; height: 6; radius: 3; color: Qt.rgba(1, 1, 1, 0.14)
                    Rectangle { width: parent.width * (ShellState.gapsIn / 20.0); height: parent.height; radius: 3; color: Theme.accent }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => { const g = Math.round((mouse.x / width) * 20); ShellState.setWindowGaps(g, g * 2); }
                        onPositionChanged: mouse => { if (pressed) { const g = Math.round((mouse.x / width) * 20); ShellState.setWindowGaps(g, g * 2); } }
                    }
                }

                Text { text: "Audio Output Devices (PipeWire)"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary }
                Repeater {
                    model: ShellState.audioSinks
                    Rectangle {
                        id: sRow
                        required property var modelData
                        Layout.fillWidth: true; implicitHeight: 30; radius: 8
                        color: modelData.active ? Qt.rgba(224/255,90/255,54/255,0.18) : Qt.rgba(37/255,42/255,52/255,0.8)
                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.09)
                        Text {
                            anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 12 }
                            text: sRow.modelData.name; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.textPrimary
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.selectAudioSink(sRow.modelData.id) }
                    }
                }
            }

            // Always-Visible Slim "Now Playing" Bar (Even When Collapsed!)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: 9
                color: Qt.rgba(14 / 255, 16 / 255, 21 / 255, 0.62)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.09)

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    spacing: 8

                    Text { text: "󰎆"; font.family: Theme.monoFont; font.pixelSize: 13; color: Theme.accent }
                    Text { text: "Now Playing:"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary }
                    Text {
                        Layout.fillWidth: true; elide: Text.ElideRight
                        text: (dashWin.player && dashWin.player.trackTitle) ? dashWin.player.trackTitle : "Rust Horizon"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary
                    }

                    Text {
                        text: "󰐊"; font.family: Theme.monoFont; font.pixelSize: 14; color: "#D7DCE8"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dashWin.player ? dashWin.player.play() : ShellState.runShell("playerctl play") }
                    }
                    Text {
                        text: "󰏤"; font.family: Theme.monoFont; font.pixelSize: 14; color: "#D7DCE8"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dashWin.player ? dashWin.player.pause() : ShellState.runShell("playerctl pause") }
                    }
                    Text {
                        text: "󰒭"; font.family: Theme.monoFont; font.pixelSize: 14; color: "#D7DCE8"
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: dashWin.player ? dashWin.player.next() : ShellState.runShell("playerctl next") }
                    }
                }
            }
        }
    }
}

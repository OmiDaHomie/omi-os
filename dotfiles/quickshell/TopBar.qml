import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS — Slim Full-Width Top Bar (TopBar.qml)
// Layout:
//   Left   : Hexagonal Coral Ring + "Omi OS" | [1] [2] [3] [4] | active window title
//   Center : "Mon Oct 12, 10:24 AM" (toggles centered Dashboard)
//   Right  : Wi-Fi, Bluetooth, Volume + slim coral slider, Battery, Bell, Power, [?]
// ============================================================================
Scope {
    id: topBarScope

    PanelWindow {
        id: barWindow

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "omi-topbar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: 34
    exclusiveZone: 34
    color: Qt.rgba(15 / 255, 17 / 255, 23 / 255, 0.85)

    // Bottom 1px hairline border
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Qt.rgba(1, 1, 1, 0.09)
    }

    // Left Section
    RowLayout {
        anchors {
            left: parent.left
            leftMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 11

        // Brand Button (Hexagon Ring Canvas + "Omi OS")
        Rectangle {
            implicitHeight: 24
            implicitWidth: brandInner.implicitWidth + 12
            radius: 6
            color: brandMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

            RowLayout {
                id: brandInner
                anchors.centerIn: parent
                spacing: 7

                Canvas {
                    width: 16; height: 16
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        ctx.strokeStyle = "#E05A36";
                        ctx.lineWidth = 1.8;
                        ctx.beginPath();
                        for (let i = 0; i < 6; i++) {
                            const a = (Math.PI / 3) * i - Math.PI / 2;
                            const px = 8 + 6.5 * Math.cos(a);
                            const py = 8 + 6.5 * Math.sin(a);
                            if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                        }
                        ctx.closePath();
                        ctx.stroke();
                        ctx.beginPath();
                        ctx.arc(8, 8, 2.8, 0, Math.PI * 2);
                        ctx.stroke();
                    }
                }

                Text {
                    text: "Omi OS"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                }
            }

            MouseArea {
                id: brandMouse
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleLauncher()
            }
        }

        // Bracketed Monospace Workspaces: [1] [2] [3] [4]
        Rectangle {
            id: wsContainer
            function wsToDesktop(wsId) {
                if (wsId === null || wsId === undefined || wsId < 1) return 1;
                return ((wsId - 1) % 10) + 1;
            }
            property int localWs: Hyprland.focusedWorkspace !== null ? wsToDesktop(Hyprland.focusedWorkspace.id) : 1
            readonly property int currentDesktop: Hyprland.focusedWorkspace !== null ? wsToDesktop(Hyprland.focusedWorkspace.id) : localWs
            implicitHeight: 23
            implicitWidth: wsRow.implicitWidth + 10
            radius: 6
            color: Qt.rgba(1, 1, 1, 0.035)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.06)

            WheelHandler {
                onWheel: event => {
                    if (event.angleDelta.y > 0) Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/switch-desktop.sh", "prev"]);
                    else if (event.angleDelta.y < 0) Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/switch-desktop.sh", "next"]);
                }
            }

            RowLayout {
                id: wsRow
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: [1, 2, 3, 4]

                    Rectangle {
                        id: wsItem
                        required property int modelData
                        readonly property bool active: wsContainer.currentDesktop === modelData

                        implicitHeight: 19
                        implicitWidth: wsTxt.implicitWidth + 10
                        radius: 4
                        color: active ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.16) : "transparent"

                        Text {
                            id: wsTxt
                            anchors.centerIn: parent
                            text: "[" + wsItem.modelData + "]"
                            font.family: Theme.monoFont
                            font.pixelSize: 12
                            font.weight: wsItem.active ? Font.Bold : Font.Medium
                            color: wsItem.active ? Theme.accentBright : Theme.textMuted
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wsContainer.localWs = wsItem.modelData;
                                Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/switch-desktop.sh", "switch", String(wsItem.modelData)]);
                            }
                        }
                    }
                }
            }
        }

        // Plain Active Window Title (no clunky box)
        Text {
            Layout.maximumWidth: 260
            elide: Text.ElideRight
            text: ShellState.hasActiveWindow
                  ? ((ShellState.activeWindowClass ? ShellState.activeWindowClass.toLowerCase() + ": " : "") + ShellState.activeWindowTitle)
                  : "Omi OS"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: "#C7CEDB"
        }
    }

    // Center Clock ("Mon Oct 12, 10:24 AM")
    Rectangle {
        anchors.centerIn: parent
        implicitHeight: 24
        implicitWidth: centerClock.implicitWidth + 16
        radius: 6
        color: clkMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.06) : "transparent"

        Text {
            id: centerClock
            anchors.centerIn: parent
            text: Qt.formatDateTime(new Date(), "ddd MMM d, h:mm AP")
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.textPrimary

            Timer {
                interval: 10000; running: true; repeat: true
                onTriggered: centerClock.text = Qt.formatDateTime(new Date(), "ddd MMM d, h:mm AP")
            }
        }

        MouseArea {
            id: clkMouse
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: ShellState.toggleControlCenter(0)
        }
    }

    // Right Section
    RowLayout {
        anchors {
            right: parent.right
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 11

        // SystemTray SNI icons (subtle, no surrounding box)
        Repeater {
            model: SystemTray.items
            Image {
                id: sniIcon
                required property var modelData
                width: 15; height: 15
                source: modelData.icon || ""
                sourceSize: Qt.size(15, 15)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) sniIcon.modelData.secondaryActivate(0, 0);
                        else sniIcon.modelData.activate(0, 0);
                    }
                }
            }
        }

        // Wi-Fi
        Text {
            text: ShellState.wifiEnabled ? "󰤨" : "󰤭"
            font.family: Theme.monoFont; font.pixelSize: 14
            color: ShellState.wifiEnabled ? "#CFD5E2" : Theme.textMuted
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.setWifiEnabled(!ShellState.wifiEnabled)
            }
        }

        // Bluetooth
        Text {
            text: ShellState.bluetoothEnabled ? "󰂯" : "󰂲"
            font.family: Theme.monoFont; font.pixelSize: 14
            color: ShellState.bluetoothEnabled ? "#CFD5E2" : Theme.textMuted
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.setBluetoothEnabled(!ShellState.bluetoothEnabled)
            }
        }

        // Volume + Slim Coral Slider
        RowLayout {
            spacing: 7
            Text {
                text: ShellState.volumeMuted ? "󰝟" : "󰕾"
                font.family: Theme.monoFont; font.pixelSize: 14
                color: "#CFD5E2"
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleMute()
                }
            }

            Item {
                implicitWidth: 58; implicitHeight: 16
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: 3.5; radius: 2
                    color: Qt.rgba(1, 1, 1, 0.16)
                    Rectangle {
                        id: volFill
                        width: parent.width * Math.min(1.0, ShellState.volumePercent / 100.0)
                        height: parent.height; radius: 2
                        color: Theme.accent
                    }
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(parent.width - 10, volFill.width - 5))
                    width: 10; height: 10; radius: 5
                    color: Theme.accentBright
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => ShellState.setVolume(Math.round((mouse.x / width) * 100))
                    onPositionChanged: mouse => { if (pressed) ShellState.setVolume(Math.round((mouse.x / width) * 100)); }
                }
            }
        }

        // Live Battery Indicator (hidden automatically on desktop PCs without a battery)
        Text {
            visible: ShellState.hasBattery
            text: "󰁹 " + ShellState.batteryPercent + "%"
            font.family: Theme.fontFamily
            font.pixelSize: 12
            color: "#CFD5E2"
        }

        // Notification / Dashboard Bell
        Text {
            text: "󰂚"
            font.family: Theme.monoFont; font.pixelSize: 14
            color: "#CFD5E2"
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleControlCenter(0)
            }
        }

        // Power Icon
        Text {
            text: "⏻"
            font.family: Theme.fontFamily; font.pixelSize: 13
            color: "#CFD5E2"
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.togglePowerMenu()
            }
        }

        // Square-Bordered [ ? ] Button
        Rectangle {
            width: 21; height: 21; radius: 5
            color: Qt.rgba(1, 1, 1, 0.04)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)

            Text {
                anchors.centerIn: parent
                text: "?"
                font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                color: Theme.textPrimary
            }

            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleCheatSheet()
            }
        }
    }
    }

    // Power Menu Popup (restored so clicking ⏻ in TopBar works cleanly)
    PanelWindow {
        id: powerPopup
        visible: ShellState.powerMenuOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "omi-power-popup"

        anchors { top: true; right: true }
        margins { top: 40; right: 12 }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 212
        implicitHeight: 280
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Qt.rgba(23 / 255, 26 / 255, 33 / 255, 0.92)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.14)

            ColumnLayout {
                anchors { fill: parent; margins: 8 }
                spacing: 4

                Repeater {
                    model: [
                        { t: "Monitor Settings", cmd: ["nwg-displays"], danger: false },
                        { t: "Task Manager",     act: "tasks",          danger: false },
                        { t: "Lock Screen",      cmd: ["sh", "-c", "hyprlock || loginctl lock-session"], danger: false },
                        { t: "Sleep",            cmd: ["systemctl", "suspend"],  danger: false },
                        { t: "Sign Out",         cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"], danger: false },
                        { t: "Restart",          cmd: ["systemctl", "reboot"],   danger: false },
                        { t: "Power Off",        cmd: ["systemctl", "poweroff"], danger: true }
                    ]

                    Rectangle {
                        id: pwrRow
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 7
                        color: pwrRowMs.containsMouse ? (modelData.danger ? "#E05C5C" : Theme.pillHover) : "transparent"

                        Text {
                            anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 10 }
                            text: pwrRow.modelData.t
                            font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium
                            color: pwrRowMs.containsMouse && pwrRow.modelData.danger ? "#FFFFFF" : Theme.textPrimary
                        }

                        MouseArea {
                            id: pwrRowMs
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (pwrRow.modelData.act === "tasks") ShellState.toggleTaskManager();
                                else { ShellState.closeAllPopups(); Quickshell.execDetached(pwrRow.modelData.cmd); }
                            }
                        }
                    }
                }
            }
        }
    }
}

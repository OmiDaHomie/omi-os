import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS — Centered Bottom Frosted Glass Dock (Dock.qml)
// Renders unified custom Omi OS dark-slate & warm-coral vector icons (Canvas)
// so no clashing third-party Firefox / VS Code brand logos break the theme.
// ============================================================================
PanelWindow {
    id: dockWindow

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "omi-dock"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors { bottom: true }

    implicitWidth: dockRow.implicitWidth + 26
    implicitHeight: 74
    exclusiveZone: 70
    color: "transparent"

    property var dockItems: [
        { title: "Applications", kind: "grid",     matchKey: "",        action: "launcher" },
        { title: "Terminal",     kind: "terminal", matchKey: "kitty",   cmd: "kitty" },
        { title: "Files (Dolphin)", kind: "folder",   matchKey: "dolphin", cmd: "dolphin" },
        { title: "Firefox",         kind: "compass",  matchKey: "firefox", cmd: "firefox" },
        { title: "App Store",       kind: "store",    matchKey: "discover", action: "store" },
        { title: "Dashboard",       kind: "sliders",  matchKey: "",        action: "controlcenter" },
        { title: "Uninstall App",   kind: "trash",    matchKey: "",        dividerBefore: true, action: "uninstall" }
    ]

    function moveDockItem(fromIdx, toIdx) {
        if (fromIdx === toIdx || toIdx < 0 || toIdx >= dockItems.length) return;
        const arr = dockItems.slice();
        const moved = arr.splice(fromIdx, 1)[0];
        arr.splice(toIdx, 0, moved);
        dockItems = arr;
    }

    function isRunning(key) {
        if (!key) return false;
        const map = ShellState.runningClasses;
        for (const cls in map) if (cls.indexOf(key) !== -1) return true;
        return false;
    }

    Rectangle {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 12
        }
        width: dockRow.implicitWidth + 22
        height: 56
        radius: 14
        color: Qt.rgba(20 / 255, 23 / 255, 30 / 255, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        RowLayout {
            id: dockRow
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: dockWindow.dockItems

                RowLayout {
                    id: dItem
                    required property var modelData
                    required property int index
                    spacing: 8

                    Rectangle {
                        visible: !!dItem.modelData.dividerBefore
                        width: 1; height: 28
                        color: Qt.rgba(1, 1, 1, 0.10)
                    }

                    Item {
                        implicitWidth: 40
                        implicitHeight: 44
                        readonly property bool activeRun: dockWindow.isRunning(dItem.modelData.matchKey)

                        // Unified Omi OS Sculpted Dark-Slate Squircle Tile
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: dMouse.containsMouse ? 0 : 3
                            width: 34; height: 34
                            radius: 8.5
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#272C38" }
                                GradientStop { position: 1.0; color: "#171A22" }
                            }
                            border.width: 1
                            border.color: dMouse.containsMouse
                                          ? Qt.rgba(234 / 255, 105 / 255, 68 / 255, 0.50)
                                          : Qt.rgba(1, 1, 1, 0.15)

                            Behavior on y { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                            Canvas {
                                anchors.fill: parent
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    ctx.lineCap = "round";
                                    ctx.lineJoin = "round";
                                    const k = dItem.modelData.kind;

                                    if (k === "grid") {
                                        ctx.fillStyle = "#E6EAF2";
                                        ctx.fillRect(8.5, 8.5, 6.5, 6.5);
                                        ctx.fillStyle = "#E05A36";
                                        ctx.fillRect(19, 8.5, 6.5, 6.5);
                                        ctx.fillStyle = "rgba(230,234,242,0.85)";
                                        ctx.fillRect(8.5, 19, 6.5, 6.5);
                                        ctx.fillStyle = "rgba(230,234,242,0.55)";
                                        ctx.fillRect(19, 19, 6.5, 6.5);
                                    } else if (k === "terminal") {
                                        ctx.strokeStyle = "#ECEFF6";
                                        ctx.lineWidth = 2.0;
                                        ctx.beginPath();
                                        ctx.moveTo(9.5, 12); ctx.lineTo(15, 17); ctx.lineTo(9.5, 22);
                                        ctx.stroke();
                                        ctx.strokeStyle = "#E05A36";
                                        ctx.beginPath();
                                        ctx.moveTo(17, 22); ctx.lineTo(24.5, 22);
                                        ctx.stroke();
                                    } else if (k === "folder") {
                                        ctx.strokeStyle = "#CFD6E4";
                                        ctx.fillStyle = "rgba(255,255,255,0.10)";
                                        ctx.lineWidth = 1.5;
                                        ctx.beginPath();
                                        ctx.moveTo(8, 11); ctx.lineTo(14, 11); ctx.lineTo(16, 13);
                                        ctx.lineTo(26, 13); ctx.lineTo(26, 24); ctx.lineTo(8, 24);
                                        ctx.closePath();
                                        ctx.fill(); ctx.stroke();
                                        ctx.strokeStyle = "#E05A36";
                                        ctx.lineWidth = 1.8;
                                        ctx.beginPath();
                                        ctx.moveTo(11.5, 16.5); ctx.lineTo(22.5, 16.5);
                                        ctx.stroke();
                                    } else if (k === "compass") {
                                        ctx.strokeStyle = "#DCE2EE";
                                        ctx.lineWidth = 1.5;
                                        ctx.beginPath();
                                        ctx.arc(17, 17, 8.2, 0, Math.PI * 2);
                                        ctx.stroke();
                                        ctx.fillStyle = "#E05A36";
                                        ctx.beginPath();
                                        ctx.moveTo(20.5, 13.5); ctx.lineTo(18.2, 18.2);
                                        ctx.lineTo(13.5, 20.5); ctx.lineTo(15.8, 15.8);
                                        ctx.closePath();
                                        ctx.fill();
                                    } else if (k === "code") {
                                        ctx.strokeStyle = "#ECEFF6";
                                        ctx.lineWidth = 1.8;
                                        ctx.beginPath();
                                        ctx.moveTo(12.5, 13); ctx.lineTo(8.5, 17); ctx.lineTo(12.5, 21);
                                        ctx.moveTo(21.5, 13); ctx.lineTo(25.5, 17); ctx.lineTo(21.5, 21);
                                        ctx.stroke();
                                        ctx.strokeStyle = "#E05A36";
                                        ctx.beginPath();
                                        ctx.moveTo(18.5, 11.8); ctx.lineTo(15.5, 22.5);
                                        ctx.stroke();
                                    } else if (k === "store") {
                                        ctx.strokeStyle = "#ECEFF6";
                                        ctx.fillStyle = "rgba(255,255,255,0.08)";
                                        ctx.lineWidth = 1.5;
                                        ctx.beginPath();
                                        ctx.rect(9.5, 13, 15, 12);
                                        ctx.fill(); ctx.stroke();
                                        ctx.strokeStyle = "#E05A36";
                                        ctx.beginPath();
                                        ctx.arc(17, 13, 4, Math.PI, 0);
                                        ctx.stroke();
                                    } else if (k === "sliders") {
                                        ctx.fillStyle = "rgba(255,255,255,0.16)";
                                        ctx.fillRect(8.5, 10.5, 17, 4.8);
                                        ctx.fillStyle = "#ECEFF6";
                                        ctx.beginPath(); ctx.arc(22, 12.9, 2.2, 0, Math.PI * 2); ctx.fill();
                                        ctx.fillStyle = "#E05A36";
                                        ctx.fillRect(8.5, 18.8, 17, 4.8);
                                        ctx.fillStyle = "#FFFFFF";
                                        ctx.beginPath(); ctx.arc(12, 21.2, 2.2, 0, Math.PI * 2); ctx.fill();
                                    } else if (k === "trash") {
                                        ctx.strokeStyle = "#C8D0DF";
                                        ctx.lineWidth = 1.5;
                                        ctx.beginPath();
                                        ctx.moveTo(9.5, 12); ctx.lineTo(24.5, 12);
                                        ctx.moveTo(11, 12.5); ctx.lineTo(12, 24.5); ctx.lineTo(22, 24.5); ctx.lineTo(23, 12.5);
                                        ctx.stroke();
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: parent.activeRun
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                            width: 4; height: 4; radius: 2
                            color: Theme.accentBright
                        }

                        MouseArea {
                            id: dMouse
                            anchors.fill: parent; hoverEnabled: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property real pressX: 0
                            property bool didDrag: false
                            onPressed: mouse => { pressX = mouse.x; didDrag = false; }
                            onPositionChanged: mouse => {
                                if (!pressed) return;
                                const dx = mouse.x - pressX;
                                if (Math.abs(dx) > 28) {
                                    didDrag = true;
                                    const dir = dx > 0 ? 1 : -1;
                                    dockWindow.moveDockItem(dItem.index, dItem.index + dir);
                                    pressX = mouse.x;
                                }
                            }
                            onClicked: {
                                if (didDrag) { didDrag = false; return; }
                                const it = dItem.modelData;
                                if (it.action === "launcher") ShellState.toggleLauncher();
                                else if (it.action === "controlcenter") ShellState.toggleControlCenter(0);
                                else if (it.action === "store") ShellState.openSoftwareStore();
                                else if (it.action === "uninstall") ShellState.toggleUninstaller();
                                else if (it.matchKey) { ShellState.closeAllPopups(); ShellState.taskbarClickApp(it.matchKey, it.cmd); }
                                else if (it.cmd) { ShellState.closeAllPopups(); ShellState.runShell(it.cmd); }
                            }
                        }
                    }
                }
            }
        }
    }
}

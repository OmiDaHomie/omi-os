import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Windows-Familiar Desktop Right-Click Surface (DesktopSurface.qml)
// Right-click anywhere on empty desktop wallpaper to access:
//   - Toggle Classic Windows Floating Mode <-> Hyprland Auto-Tile Mode
//   - Personalize (Dark/Light & Wallpaper)
//   - Hyprland Studio (Live Corner Rounding, Gaps, Blur & Accent Customizer)
//   - Open Terminal, Open File Explorer, Task Manager, Keybind Guide
// ============================================================================
Scope {
    id: desktopScope

    // Transparent desktop background listener sitting behind all windows
    PanelWindow {
        id: bgClickCatcher

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "omi-desktop-surface"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ShellState.openDesktopMenu(mouse.x, mouse.y);
                } else {
                    ShellState.closeAllPopups();
                }
            }
        }
    }

    // Floating Frosted-Glass Desktop Context Menu Overlay
    PanelWindow {
        id: contextMenuOverlay
        visible: ShellState.desktopMenuOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "omi-desktop-menu"
        WlrLayershell.keyboardFocus: ShellState.desktopMenuOpen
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

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ShellState.openDesktopMenu(mouse.x, mouse.y);
                } else {
                    ShellState.closeAllPopups();
                }
            }
        }

        Rectangle {
            id: menuBox
            width: 268
            height: menuCol.implicitHeight + 18
            x: Math.max(12, Math.min(parent.width - width - 16, ShellState.desktopMenuX))
            y: Math.max(58, Math.min(parent.height - height - 82, ShellState.desktopMenuY))
            radius: Theme.radiusLarge
            color: Theme.glass
            border.width: Theme.borderWidth
            border.color: Theme.borderGlass

            MouseArea { anchors.fill: parent }

            readonly property var entries: [
                {
                    icon: ShellState.desktopMode === "floating" ? "ó°–²" : "ó°–¯",
                    label: ShellState.desktopMode === "floating"
                           ? "Switch to Auto-Tile Mode"
                           : "Switch to Windows Floating Mode",
                    tag: "Mode",
                    action: "mode"
                },
                {
                    icon: "ó°”Ž",
                    label: "Personalize Theme & Wallpaper",
                    tag: "",
                    action: "personalize"
                },
                {
                    icon: "ó°’“",
                    label: "Hyprland Studio (Gaps & Blur)",
                    tag: "Live",
                    action: "studio",
                    dividerAfter: true
                },
                {
                    icon: "ó°†",
                    label: "Open Terminal Here",
                    tag: "Win+â†µ",
                    cmd: "kitty"
                },
                {
                    icon: "ó°‰‹",
                    label: "Open Dolphin Files",
                    tag: "Win+E",
                    cmd: "dolphin",
                    dividerAfter: true
                },
                {
                    icon: "ó°ˆŠ",
                    label: "Task Manager",
                    tag: "Ctrl+â‡§+Esc",
                    action: "taskmgr"
                },
                {
                    icon: "ó°˜¥",
                    label: "Shortcuts & Mouse Guide",
                    tag: "Win+?",
                    action: "cheatsheet"
                }
            ]

            ColumnLayout {
                id: menuCol
                anchors {
                    fill: parent
                    margins: 9
                }
                spacing: 3

                Repeater {
                    model: menuBox.entries

                    ColumnLayout {
                        id: ctxDelegate
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 3

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: Theme.radiusSmall
                            color: itemMouse.containsMouse ? Theme.accent : "transparent"

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: 10
                                    rightMargin: 10
                                }
                                spacing: 10

                                Text {
                                    text: ctxDelegate.modelData.icon
                                    font.family: Theme.monoFont
                                    font.pixelSize: 15
                                    color: itemMouse.containsMouse ? "#FFFFFF" : Theme.accentBright
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: ctxDelegate.modelData.label
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: itemMouse.containsMouse ? "#FFFFFF" : Theme.textPrimary
                                }

                                Text {
                                    visible: (ctxDelegate.modelData.tag || "").length > 0
                                    text: ctxDelegate.modelData.tag || ""
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: itemMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.85) : Theme.textMuted
                                }
                            }

                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const e = ctxDelegate.modelData;
                                    ShellState.closeAllPopups();
                                    if (e.action === "mode") {
                                        ShellState.toggleDesktopMode();
                                    } else if (e.action === "personalize") {
                                        ShellState.toggleControlCenter(0);
                                    } else if (e.action === "studio") {
                                        ShellState.toggleControlCenter(1);
                                    } else if (e.action === "taskmgr") {
                                        ShellState.toggleTaskManager();
                                    } else if (e.action === "cheatsheet") {
                                        ShellState.toggleCheatSheet();
                                    } else if (e.cmd) {
                                        ShellState.runShell(e.cmd);
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: !!ctxDelegate.modelData.dividerAfter
                            Layout.fillWidth: true
                            height: 1
                            color: Theme.borderGlass
                        }
                    }
                }
            }
        }
    }
}

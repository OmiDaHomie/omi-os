import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Windows-Familiar Keybind & Mouse Guide (CheatSheet.qml)
// Triggered via: Win + ? (or Win + /), Desktop Right-Click, or Top Bar [ ? ]
// ============================================================================
PanelWindow {
    id: cheatWindow
    visible: ShellState.cheatSheetOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-cheatsheet"
    WlrLayershell.keyboardFocus: ShellState.cheatSheetOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.44)

    readonly property var sections: [
        {
            title: "Mouse & Trackpad (Just Like Windows)",
            icon: "ó°½",
            items: [
                { keys: "Right-Click Desktop",      action: "Personalize, Hyprland Studio & Quick Menu" },
                { keys: "Drag Any Border / Corner", action: "Resize tiled or floating window" },
                { keys: "Win + Left / Right Drag",  action: "Move or resize window from anywhere" },
                { keys: "Click Dock App Icon",      action: "Launch â†’ Focus â†’ Minimize â†’ Restore" },
                { keys: "3-Finger Trackpad Swipe",  action: "Glide horizontally between workspaces" }
            ]
        },
        {
            title: "Windows Muscle-Memory Shortcuts",
            icon: "ó°€»",
            items: [
                { keys: "Win (Tap) / Alt + Space",  action: "Start Menu & App Search" },
                { keys: "Win + E",                  action: "Open File Explorer (Thunar)" },
                { keys: "Win + D",                  action: "Show Desktop (minimize/restore all)" },
                { keys: "Win + V",                  action: "Clipboard History Popup" },
                { keys: "Ctrl + Shift + Esc",       action: "Visual Omi Task Manager" }
            ]
        },
        {
            title: "Window Control & Desktop Modes",
            icon: "ó°–¯",
            items: [
                { keys: "Alt + F4  /  Win + Q",     action: "Close active window" },
                { keys: "Win + M  /  Win + F",      action: "Minimize to Dock  /  Maximize" },
                { keys: "Win + Space",              action: "Float or Tile active window" },
                { keys: "Win + Shift + Space",      action: "Switch Auto-Tile â†” Windows Floating Mode" },
                { keys: "Alt + Tab  /  Win + Tab",  action: "Visual Window Switcher" }
            ]
        },
        {
            title: "Hyprland Power & Workspaces",
            icon: "ó°¹",
            items: [
                { keys: "Win + I  /  Win + A",      action: "Quick Settings & Hyprland Studio" },
                { keys: "Win + Enter",              action: "Open Kitty Acrylic Terminal" },
                { keys: "Win + Shift + Arrows",     action: "Aero-Snap floating or move tiled window" },
                { keys: "Win + 1 .. 4",             action: "Switch Workspaces 1â€“4" },
                { keys: "Win + Shift + S",          action: "Snipping Tool (Screenshot to Clipboard)" }
            ]
        }
    ]

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closeAllPopups()
    }

    Rectangle {
        id: modalCard
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 880)
        height: Math.min(parent.height - 80, modalLayout.implicitHeight + 44)
        radius: Theme.radiusLarge
        color: Theme.glass
        border.width: Theme.borderWidth
        border.color: Theme.borderGlass
        focus: true

        Keys.onEscapePressed: ShellState.closeAllPopups()
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: modalLayout
            anchors { fill: parent; margins: 22 }
            spacing: 18

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    width: 38; height: 38; radius: 10
                    color: Theme.accent
                    border.width: 1; border.color: Theme.accentBright
                    Text {
                        anchors.centerIn: parent
                        text: "?"
                        font.family: Theme.fontFamily; font.pixelSize: 19; font.weight: Font.Bold
                        color: "#FFFFFF"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "Omi OS â€” Windows Ease + Hyprland Power"
                        font.family: Theme.fontFamily; font.pixelSize: 17; font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: "Every Windows shortcut you already know works hereâ€”plus live Hyprland Studio customization."
                        font.family: Theme.fontFamily; font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                }

                Rectangle {
                    implicitHeight: 30
                    implicitWidth: closeLabel.implicitWidth + 20
                    radius: 8
                    color: closeCheatMouse.containsMouse ? Theme.pillHover : Theme.pillSurface
                    border.width: 1; border.color: Theme.borderGlass

                    Text {
                        id: closeLabel
                        anchors.centerIn: parent
                        text: "Close  (Esc)"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium
                        color: Theme.textPrimary
                    }

                    MouseArea {
                        id: closeCheatMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.closeAllPopups()
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 14
                columnSpacing: 14

                Repeater {
                    model: cheatWindow.sections

                    Rectangle {
                        id: secCard
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        implicitHeight: cardInner.implicitHeight + 26
                        radius: Theme.radiusMedium
                        color: Theme.cardSurface
                        border.width: 1; border.color: Theme.borderGlass

                        ColumnLayout {
                            id: cardInner
                            anchors { fill: parent; margins: 13 }
                            spacing: 9

                            RowLayout {
                                spacing: 8
                                Text { text: secCard.modelData.icon; font.family: Theme.monoFont; font.pixelSize: 15; color: Theme.accentBright }
                                Text { text: secCard.modelData.title; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.textPrimary }
                            }

                            Repeater {
                                model: secCard.modelData.items

                                RowLayout {
                                    id: kbRow
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        implicitHeight: 24
                                        implicitWidth: keyText.implicitWidth + 14
                                        radius: 6
                                        color: Theme.base
                                        border.width: 1; border.color: Theme.borderAccent

                                        Text {
                                            id: keyText
                                            anchors.centerIn: parent
                                            text: kbRow.modelData.keys
                                            font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold
                                            color: Theme.accentBright
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: kbRow.modelData.action
                                        font.family: Theme.fontFamily; font.pixelSize: 12
                                        color: Theme.textSecondary
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

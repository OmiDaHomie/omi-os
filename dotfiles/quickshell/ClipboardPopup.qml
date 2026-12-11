import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Windows 11-Style Visual Clipboard History (ClipboardPopup.qml)
// Triggered via: Win + V (Super + V) or TopBar / Start Menu
// ============================================================================
PanelWindow {
    id: clipWindow
    visible: ShellState.clipboardOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-clipboard"
    WlrLayershell.keyboardFocus: ShellState.clipboardOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.30)

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closeAllPopups()
    }

    Rectangle {
        anchors.centerIn: parent
        width: 440
        height: 460
        radius: Theme.radiusLarge
        color: Theme.glass
        border.width: Theme.borderWidth
        border.color: Theme.borderGlass
        focus: true

        Keys.onEscapePressed: ShellState.closeAllPopups()
        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 18
            }
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "ó°…"
                    font.family: Theme.monoFont
                    font.pixelSize: 18
                    color: Theme.accentBright
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "Clipboard History  (Win + V)"
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: "Click any item to restore it to your active clipboard"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                }

                Rectangle {
                    visible: ShellState.clipboardItems.length > 0
                    implicitHeight: 26
                    implicitWidth: clearTxt.implicitWidth + 16
                    radius: 7
                    color: clearMouse.containsMouse ? Theme.danger : Theme.pillSurface
                    border.width: 1; border.color: Theme.borderGlass

                    Text {
                        id: clearTxt
                        anchors.centerIn: parent
                        text: "Clear All"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: clearMouse.containsMouse ? "#FFFFFF" : Theme.textSecondary
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.clearClipboardHistory()
                    }
                }
            }

            // Empty State
            Rectangle {
                visible: ShellState.clipboardItems.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.radiusMedium
                color: Theme.cardSurface
                border.width: 1
                border.color: Theme.borderGlass

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "ó°…Œ"
                        font.family: Theme.monoFont
                        font.pixelSize: 28
                        color: Theme.textMuted
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Your clipboard history is empty"
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: Theme.textPrimary
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Copy text or take a Win + Shift + S snip to see items here."
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                }
            }

            // Clipboard Entries List
            ListView {
                visible: ShellState.clipboardItems.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 7
                model: ShellState.clipboardItems

                delegate: Rectangle {
                    id: clipRow
                    required property var modelData
                    width: ListView.view.width
                    height: 52
                    radius: Theme.radiusMedium
                    color: clipItemMouse.containsMouse ? Theme.accentSoft : Theme.cardSurface
                    border.width: 1
                    border.color: clipItemMouse.containsMouse ? Theme.borderAccent : Theme.borderGlass

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 12
                            rightMargin: 12
                        }
                        spacing: 10

                        Text {
                            Layout.fillWidth: true
                            text: clipRow.modelData.preview
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WrapAnywhere
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.textPrimary
                        }

                        Text {
                            visible: clipItemMouse.containsMouse
                            text: "Copy"
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.accentBright
                        }
                    }

                    MouseArea {
                        id: clipItemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.activateClipboardItem(clipRow.modelData.id)
                    }
                }
            }
        }
    }
}

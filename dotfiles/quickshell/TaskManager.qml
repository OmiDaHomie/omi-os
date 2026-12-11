import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Visual Task Manager (TaskManager.qml)
// Triggered via: Ctrl + Shift + Esc, Desktop Right-Click Menu, or System Vitals
// ============================================================================
PanelWindow {
    id: taskWindow
    visible: ShellState.taskManagerOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-taskmanager"
    WlrLayershell.keyboardFocus: ShellState.taskManagerOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(0, 0, 0, 0.38)

    property string selectedPid: ""
    property string selectedName: ""

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.closeAllPopups()
    }

    Rectangle {
        anchors.centerIn: parent
        width: 580
        height: 520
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
                margins: 20
            }
            spacing: 14

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    width: 34; height: 34; radius: 9
                    color: Theme.accentSoft
                    border.width: 1; border.color: Theme.borderAccent
                    Text {
                        anchors.centerIn: parent
                        text: "ó°ˆŠ"
                        font.family: Theme.monoFont
                        font.pixelSize: 17
                        color: Theme.accentBright
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "Omi Task Manager"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: "Live CPU & Memory telemetry Â· Ctrl + Shift + Esc"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                }

                Rectangle {
                    width: 28; height: 28; radius: 8
                    color: closeTmMouse.containsMouse ? Theme.pillHover : Theme.pillSurface
                    border.width: 1; border.color: Theme.borderGlass
                    Text { anchors.centerIn: parent; text: "âœ•"; font.pixelSize: 12; color: Theme.textSecondary }
                    MouseArea {
                        id: closeTmMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.closeAllPopups()
                    }
                }
            }

            // Summary Gauges Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Theme.radiusMedium
                    color: Theme.cardSurface
                    border.width: 1; border.color: Theme.borderGlass

                    ColumnLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 5
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "CPU Usage"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary; Layout.fillWidth: true }
                            Text { text: ShellState.cpuPercent + "%"; font.family: Theme.monoFont; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.accentBright }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 6; radius: 3; color: Theme.pillActive
                            Rectangle { width: parent.width * (ShellState.cpuPercent / 100.0); height: parent.height; radius: 3; color: Theme.accentBright }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Theme.radiusMedium
                    color: Theme.cardSurface
                    border.width: 1; border.color: Theme.borderGlass

                    ColumnLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 5
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Memory"; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary; Layout.fillWidth: true }
                            Text { text: ShellState.ramLabel; font.family: Theme.monoFont; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.textPrimary }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 6; radius: 3; color: Theme.pillActive
                            Rectangle { width: parent.width * (ShellState.ramPercent / 100.0); height: parent.height; radius: 3; color: Theme.accent }
                        }
                    }
                }
            }

            // Column Headers
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: 7
                color: Theme.pillSurface

                RowLayout {
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    Text { text: "Process Name"; Layout.fillWidth: true; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.textMuted }
                    Text { text: "PID"; Layout.preferredWidth: 70; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.textMuted }
                    Text { text: "CPU"; Layout.preferredWidth: 64; horizontalAlignment: Text.AlignRight; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.textMuted }
                    Text { text: "Memory"; Layout.preferredWidth: 68; horizontalAlignment: Text.AlignRight; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.textMuted }
                }
            }

            // Live Process List
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: ShellState.topProcesses

                delegate: Rectangle {
                    id: procRow
                    required property var modelData
                    readonly property bool selected: taskWindow.selectedPid === modelData.pid

                    width: ListView.view.width
                    height: 34
                    radius: 7
                    color: selected ? Theme.accent : (pMouse.containsMouse ? Theme.pillHover : "transparent")

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        Text {
                            text: procRow.modelData.name
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: procRow.selected ? "#FFFFFF" : Theme.textPrimary
                        }
                        Text {
                            text: procRow.modelData.pid
                            Layout.preferredWidth: 70
                            font.family: Theme.monoFont
                            font.pixelSize: 12
                            color: procRow.selected ? "#FFFFFF" : Theme.textMuted
                        }
                        Text {
                            text: procRow.modelData.cpu
                            Layout.preferredWidth: 64
                            horizontalAlignment: Text.AlignRight
                            font.family: Theme.monoFont
                            font.pixelSize: 12
                            color: procRow.selected ? "#FFFFFF" : Theme.accentBright
                        }
                        Text {
                            text: procRow.modelData.mem
                            Layout.preferredWidth: 68
                            horizontalAlignment: Text.AlignRight
                            font.family: Theme.monoFont
                            font.pixelSize: 12
                            color: procRow.selected ? "#FFFFFF" : Theme.textSecondary
                        }
                    }

                    MouseArea {
                        id: pMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            taskWindow.selectedPid = procRow.modelData.pid;
                            taskWindow.selectedName = procRow.modelData.name;
                        }
                    }
                }
            }

            // Footer with "Open htop" & Windows-style "End Task" button
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    implicitHeight: 34
                    implicitWidth: htopTxt.implicitWidth + 24
                    radius: 8
                    color: htopMouse.containsMouse ? Theme.pillHover : Theme.pillSurface
                    border.width: 1; border.color: Theme.borderGlass

                    Text {
                        id: htopTxt
                        anchors.centerIn: parent
                        text: "Advanced Terminal Monitor (htop)"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.textSecondary
                    }

                    MouseArea {
                        id: htopMouse
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.closeAllPopups();
                            ShellState.runShell("kitty -e htop");
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    enabled: taskWindow.selectedPid !== ""
                    opacity: enabled ? 1.0 : 0.45
                    implicitHeight: 34
                    implicitWidth: endTxt.implicitWidth + 28
                    radius: 8
                    color: Theme.danger

                    Text {
                        id: endTxt
                        anchors.centerIn: parent
                        text: taskWindow.selectedName ? ("End Task (" + taskWindow.selectedName + ")") : "End Task"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: "#FFFFFF"
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (taskWindow.selectedPid !== "") {
                                ShellState.endProcess(taskWindow.selectedPid);
                                taskWindow.selectedPid = "";
                                taskWindow.selectedName = "";
                            }
                        }
                    }
                }
            }
        }
    }
}

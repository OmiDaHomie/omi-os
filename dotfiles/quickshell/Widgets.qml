import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Bottom-Right Compact Desktop Widgets (Widgets.qml)
// Matches the Omi OS reference design:
//   - Top Row: Dual Coral Waveform Sparkline Card + Mini Monthly Calendar Square
//   - Bottom : Compact "Omi OS Shortcuts (Super Key)" 2-Column Reference Card
// ============================================================================
PanelWindow {
    id: brWidgets

    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "omi-widgets"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        bottom: true
        right: true
    }
    margins {
        bottom: 16
        right: 18
    }

    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 320
    implicitHeight: rootCol.implicitHeight + 4
    color: "transparent"

    property var waveTop: [0.35, 0.30, 0.34, 0.72, 0.36, 0.48, 0.28, 0.65, 0.38, 0.44, 0.32, 0.56]
    property var waveBot: [0.18, 0.24, 0.16, 0.28, 0.20, 0.25, 0.19, 0.23, 0.20, 0.26, 0.18, 0.22]

    Timer {
        interval: 2200; running: true; repeat: true
        onTriggered: {
            const a = brWidgets.waveTop.slice(1);
            a.push(Math.min(0.92, Math.max(0.18, ShellState.cpuPercent / 100.0 + 0.18)));
            brWidgets.waveTop = a;
            sparkCanvas.requestPaint();
        }
    }

    function miniCalCells() {
        const now = new Date();
        const first = new Date(now.getFullYear(), now.getMonth(), 1).getDay();
        const days = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < first; i++) out.push({ t: "", today: false });
        for (let d = 1; d <= days; d++) out.push({ t: String(d), today: d === now.getDate() });
        return out;
    }

    ColumnLayout {
        id: rootCol
        width: parent.width
        spacing: 10

        // Top Pair: Sparklines + Mini Calendar
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 44
            spacing: 10

            // Dual Coral Waveform Sparklines
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 98
                radius: 11
                color: Qt.rgba(19 / 255, 22 / 255, 29 / 255, 0.78)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.09)

                Canvas {
                    id: sparkCanvas
                    anchors { fill: parent; margins: 10 }
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);

                        // Subtle grid lines
                        ctx.strokeStyle = "rgba(255,255,255,0.06)";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.moveTo(0, height * 0.28); ctx.lineTo(width, height * 0.28);
                        ctx.moveTo(0, height * 0.72); ctx.lineTo(width, height * 0.72);
                        ctx.stroke();

                        // Upper coral waveform
                        const pts = brWidgets.waveTop;
                        ctx.strokeStyle = "#EA6944";
                        ctx.lineWidth = 1.6;
                        ctx.beginPath();
                        for (let i = 0; i < pts.length; i++) {
                            const px = (i / (pts.length - 1)) * width;
                            const py = height * 0.48 - pts[i] * (height * 0.40);
                            if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
                        }
                        ctx.stroke();

                        // Lower muted copper waveform
                        const bpts = brWidgets.waveBot;
                        ctx.strokeStyle = "#C85334";
                        ctx.lineWidth = 1.4;
                        ctx.beginPath();
                        for (let j = 0; j < bpts.length; j++) {
                            const bx = (j / (bpts.length - 1)) * width;
                            const by = height * 0.90 - bpts[j] * (height * 0.26);
                            if (j === 0) ctx.moveTo(bx, by); else ctx.lineTo(bx, by);
                        }
                        ctx.stroke();
                    }
                }
            }

            // Mini Calendar Square
            Rectangle {
                implicitWidth: 124
                implicitHeight: 98
                radius: 11
                color: Qt.rgba(19 / 255, 22 / 255, 29 / 255, 0.78)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.09)

                GridLayout {
                    anchors { fill: parent; margins: 8 }
                    columns: 7
                    rowSpacing: 1
                    columnSpacing: 1

                    Repeater {
                        model: ["S", "M", "T", "W", "T", "F", "S"]
                        Text {
                            required property string modelData
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            font.family: Theme.fontFamily; font.pixelSize: 8; font.weight: Font.Bold
                            color: Theme.textMuted
                        }
                    }

                    Repeater {
                        model: brWidgets.miniCalCells()
                        Rectangle {
                            id: mcCell
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 11
                            radius: 3
                            color: modelData.today ? Theme.accent : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: mcCell.modelData.t
                                font.family: Theme.fontFamily; font.pixelSize: 8
                                font.weight: mcCell.modelData.today ? Font.Bold : Font.Normal
                                color: mcCell.modelData.today ? "#FFFFFF" : "#AEB6C7"
                            }
                        }
                    }
                }
            }
        }

        // Bottom Card: Omi OS Shortcuts (Super Key)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: scInner.implicitHeight + 22
            radius: 11
            color: Qt.rgba(19 / 255, 22 / 255, 29 / 255, 0.78)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.09)

            ColumnLayout {
                id: scInner
                anchors { fill: parent; margins: 11 }
                spacing: 6

                Text {
                    text: "Omi OS Shortcuts (Super Key)"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: "#E5E9F2"
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 3
                        RowLayout { Text { text: "Super + Enter"; font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Terminal"; font.pixelSize: 10; color: Theme.textMuted } }
                        RowLayout { Text { text: "Super + E";     font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Files";    font.pixelSize: 10; color: Theme.textMuted } }
                        RowLayout { Text { text: "Super + 1..4";  font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Workspace";font.pixelSize: 10; color: Theme.textMuted } }
                    }

                    Rectangle { width: 1; height: 42; color: Qt.rgba(1, 1, 1, 0.09) }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 3
                        RowLayout { Text { text: "Super + Space"; font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Float/Tile"; font.pixelSize: 10; color: Theme.textMuted } }
                        RowLayout { Text { text: "Super + Q";     font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Close";      font.pixelSize: 10; color: Theme.textMuted } }
                        RowLayout { Text { text: "Super + ?";     font.pixelSize: 10; color: "#B4BCCF"; Layout.fillWidth: true } Text { text: "Cheat Sheet";font.pixelSize: 10; color: Theme.textMuted } }
                    }
                }
            }
        }
    }
}

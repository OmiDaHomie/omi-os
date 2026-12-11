import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” Point-and-Click App Uninstaller Modal (AppUninstaller.qml)
// Triggered by clicking the Trashcan icon on the Bottom Dock.
// Resolves the owning Arch package via `pacman -Qoq` and confirms safely in Kitty.
// ============================================================================
PanelWindow {
    id: uninstallWin
    visible: ShellState.uninstallerOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-uninstaller"
    WlrLayershell.keyboardFocus: ShellState.uninstallerOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(5 / 255, 7 / 255, 11 / 255, 0.46)

    property string query: ""
    property string confirmId: ""
    property var filteredApps: []

    function rebuildList() {
        const q = query.trim().toLowerCase();
        const out = [];
        const sysApps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        for (let i = 0; i < sysApps.length; i++) {
            const e = sysApps[i];
            if (!e || !e.name) continue;
            if (q === "" || e.name.toLowerCase().indexOf(q) !== -1) {
                const bin = (e.command && e.command.length > 0) ? e.command[0] : "";
                out.push({ id: e.id || e.name, name: e.name, bin: bin, comment: e.comment || "Installed Application" });
            }
            if (out.length >= 24) break;
        }
        filteredApps = out;
    }

    onVisibleChanged: {
        if (visible) {
            query = "";
            confirmId = "";
            searchBox.text = "";
            rebuildList();
            searchBox.forceActiveFocus();
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ShellState.closeAllPopups() }

    Rectangle {
        anchors.centerIn: parent
        width: 500
        height: 460
        radius: 14
        color: Qt.rgba(24 / 255, 27 / 255, 34 / 255, 0.90)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors { fill: parent; margins: 18 }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 1
                    Text { text: "Which app would you like to delete?"; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.textPrimary }
                    Text { text: "Safely uninstalls the owning Arch package & unused dependencies"; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.textSecondary }
                }
                Rectangle {
                    width: 26; height: 26; radius: 7; color: Theme.pillSurface
                    Text { anchors.centerIn: parent; text: "âœ•"; font.pixelSize: 11; color: Theme.textSecondary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAllPopups() }
                }
            }

            Rectangle {
                Layout.fillWidth: true; implicitHeight: 38; radius: 9
                color: Theme.base; border.width: 1; border.color: searchBox.activeFocus ? Theme.accentBright : Theme.borderGlass
                TextInput {
                    id: searchBox
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontFamily; font.pixelSize: 13; color: Theme.textPrimary
                    onTextChanged: { uninstallWin.query = text; uninstallWin.rebuildList(); }
                    Keys.onEscapePressed: ShellState.closeAllPopups()
                }
                Text {
                    visible: searchBox.text.length === 0
                    anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 12 }
                    text: "Search installed apps to uninstallâ€¦"
                    font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textMuted
                }
            }

            ListView {
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true; spacing: 5
                model: uninstallWin.filteredApps

                delegate: Rectangle {
                    id: uRow
                    required property var modelData
                    readonly property bool confirming: uninstallWin.confirmId === modelData.id

                    width: ListView.view.width; height: 48; radius: 9
                    color: Theme.cardSurface; border.width: 1; border.color: confirming ? "#E05C5C" : Theme.borderGlass

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
                        spacing: 10

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: uRow.modelData.name; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary }
                            Text { Layout.fillWidth: true; elide: Text.ElideRight; text: uRow.modelData.comment; font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.textSecondary }
                        }

                        Rectangle {
                            implicitHeight: 28
                            implicitWidth: uBtnLbl.implicitWidth + 18
                            radius: 7
                            color: uRow.confirming ? "#E05C5C" : Theme.pillSurface
                            border.width: 1; border.color: uRow.confirming ? "#FF7B7B" : Theme.borderGlass

                            Text {
                                id: uBtnLbl
                                anchors.centerIn: parent
                                text: uRow.confirming ? "Confirm Delete" : "Uninstall"
                                font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold
                                color: uRow.confirming ? "#FFFFFF" : Theme.textPrimary
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!uRow.confirming) {
                                        uninstallWin.confirmId = uRow.modelData.id;
                                    } else {
                                        ShellState.uninstallApp(uRow.modelData.name, uRow.modelData.bin);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Open Deleted Files (Dolphin Trash) â€º"
                    font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.accentBright
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { ShellState.closeAllPopups(); Quickshell.execDetached(["dolphin", "trash:/"]); }
                    }
                }
            }
        }
    }
}

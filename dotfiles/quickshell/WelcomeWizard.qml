import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS â€” First-Boot Guided Welcome Wizard (WelcomeWizard.qml)
// Launches automatically when ~/.config/omi-os/.welcomed does not exist yet:
//   Step 1: Style & Window Mode (Hybrid Floating Default vs Auto-Tiling + Accent)
//   Step 2: Quick App Bundles (Firefox/Zen, Discord, Steam + Proton, VS Code, LibreOffice)
//   Step 3: Interactive 30-Second Desktop Tour (Top Bar, ? Cheat Sheet, Control Center)
// ============================================================================
PanelWindow {
    id: wizardWin
    visible: ShellState.welcomeWizardOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-welcome"
    WlrLayershell.keyboardFocus: ShellState.welcomeWizardOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(5 / 255, 7 / 255, 11 / 255, 0.56)

    property int step: 0 // 0, 1, 2
    property var selectedApps: ({
        "firefox": true,
        "discord": false,
        "steam": false,
        "code": false,
        "libreoffice-fresh": false
    })

    readonly property var appCatalog: [
        { pkg: "firefox",           name: "Firefox / Zen Web Browser", desc: "Fast privacy-focused Wayland web browser" },
        { pkg: "discord",           name: "Discord",                   desc: "Voice, video, and community chat" },
        { pkg: "steam",             name: "Steam + Proton Gaming",     desc: "Play Windows & Linux games out of the box" },
        { pkg: "code",              name: "VS Code (OSS)",             desc: "Modern code & dotfiles editor" },
        { pkg: "libreoffice-fresh", name: "LibreOffice Suite",         desc: "Documents, spreadsheets, and presentations" }
    ]

    function finishOnboarding() {
        const list = [];
        for (const k in selectedApps) {
            if (selectedApps[k]) list.push(k);
        }
        ShellState.completeWelcomeWizard(list);
    }

    Rectangle {
        anchors.centerIn: parent
        width: 600
        height: 470
        radius: 14
        color: Qt.rgba(24 / 255, 27 / 255, 34 / 255, 0.88)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        ColumnLayout {
            anchors { fill: parent; margins: 24 }
            spacing: 16

            // Step Progress Indicator Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: wizardWin.step === 0 ? "Welcome to Omi OS â€” Choose Your Workflow"
                            : (wizardWin.step === 1 ? "Quick Starter App Bundles"
                                                    : "30-Second Interactive Tour")
                        font.family: Theme.fontFamily; font.pixelSize: 17; font.weight: Font.Bold
                        color: Theme.textPrimary
                    }
                    Text {
                        text: "Step " + (wizardWin.step + 1) + " of 3 Â· Beginner-First Arch Linux + Hyprland"
                        font.family: Theme.fontFamily; font.pixelSize: 12
                        color: Theme.textSecondary
                    }
                }

                Repeater {
                    model: [0, 1, 2]
                    Rectangle {
                        required property int modelData
                        width: wizardWin.step === modelData ? 26 : 10
                        height: 6; radius: 3
                        color: wizardWin.step >= modelData ? Theme.accentBright : Qt.rgba(1, 1, 1, 0.15)
                        Behavior on width { NumberAnimation { duration: 150 } }
                    }
                }
            }

            // ================================================================
            // STEP 1: Window Mode (Hybrid Floating Default vs Auto-Tiling) + Accent
            // ================================================================
            ColumnLayout {
                visible: wizardWin.step === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    // Hybrid Floating Mode Card (Default)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 156
                        radius: 12
                        color: ShellState.desktopMode === "floating"
                               ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.16)
                               : Theme.cardSurface
                        border.width: ShellState.desktopMode === "floating" ? 2 : 1
                        border.color: ShellState.desktopMode === "floating" ? Theme.accentBright : Theme.borderGlass

                        ColumnLayout {
                            anchors { fill: parent; margins: 14 }
                            spacing: 6
                            RowLayout {
                                Text { text: "Hybrid Floating Mode"; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.textPrimary; Layout.fillWidth: true }
                                Rectangle {
                                    implicitWidth: 56; implicitHeight: 19; radius: 5; color: Theme.accent
                                    Text { anchors.centerIn: parent; text: "Default"; font.pixelSize: 10; font.weight: Font.Bold; color: "#FFFFFF" }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: "Familiar Windows & macOS feel: drag any border to resize, magnetic edge snapping, and minimize to Dockâ€”tile only when you want."
                                font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setDesktopMode("floating")
                        }
                    }

                    // Auto-Tiling Mode Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 156
                        radius: 12
                        color: ShellState.desktopMode === "tiling"
                               ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.16)
                               : Theme.cardSurface
                        border.width: ShellState.desktopMode === "tiling" ? 2 : 1
                        border.color: ShellState.desktopMode === "tiling" ? Theme.accentBright : Theme.borderGlass

                        ColumnLayout {
                            anchors { fill: parent; margins: 14 }
                            spacing: 6
                            Text { text: "Hyprland Auto-Tiling"; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.textPrimary }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                text: "Windows arrange themselves automatically into a crisp, zero-overlap grid as you open them. Toggle any window float with Super + Space."
                                font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary
                            }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setDesktopMode("tiling")
                        }
                    }
                }

                // Accent Color Picker
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 74
                    radius: 11
                    color: Theme.cardSurface
                    border.width: 1; border.color: Theme.borderGlass

                    RowLayout {
                        anchors { fill: parent; margins: 14 }
                        spacing: 10

                        Text {
                            text: "Accent Theme"
                            font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold
                            color: Theme.textPrimary
                            Layout.fillWidth: true
                        }

                        Repeater {
                            model: [
                                { label: "Coral",   p: "#E05A36", b: "#FF6B4A" },
                                { label: "Azure",   p: "#2563EB", b: "#60A5FA" },
                                { label: "Emerald", p: "#059669", b: "#34D399" },
                                { label: "Violet",  p: "#7C3AED", b: "#A78BFA" },
                                { label: "Amber",   p: "#D97706", b: "#FBBF24" }
                            ]

                            Rectangle {
                                id: wizAcc
                                required property var modelData
                                width: 64; height: 32; radius: 8
                                color: modelData.p
                                border.width: Theme.accentPrimaryHex === modelData.p ? 2 : 1
                                border.color: Theme.accentPrimaryHex === modelData.p ? "#FFFFFF" : Qt.rgba(1, 1, 1, 0.15)
                                Text { anchors.centerIn: parent; text: wizAcc.modelData.label; font.pixelSize: 11; font.weight: Font.Bold; color: "#FFFFFF" }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.setAccentColors(wizAcc.modelData.p, wizAcc.modelData.b)
                                }
                            }
                        }
                    }
                }
            }

            // ================================================================
            // STEP 2: Quick App Bundles Checkboxes
            // ================================================================
            ColumnLayout {
                visible: wizardWin.step === 1
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8

                Repeater {
                    model: wizardWin.appCatalog

                    Rectangle {
                        id: bundleRow
                        required property var modelData
                        readonly property bool isChecked: !!wizardWin.selectedApps[modelData.pkg]

                        Layout.fillWidth: true
                        implicitHeight: 52
                        radius: 10
                        color: isChecked ? Qt.rgba(224 / 255, 90 / 255, 54 / 255, 0.14) : Theme.cardSurface
                        border.width: 1
                        border.color: isChecked ? Theme.accentBright : Theme.borderGlass

                        RowLayout {
                            anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                            spacing: 12

                            Rectangle {
                                width: 20; height: 20; radius: 5
                                color: bundleRow.isChecked ? Theme.accent : Qt.rgba(1, 1, 1, 0.06)
                                border.width: 1; border.color: bundleRow.isChecked ? Theme.accentBright : Qt.rgba(1, 1, 1, 0.22)
                                Text {
                                    visible: bundleRow.isChecked
                                    anchors.centerIn: parent; text: "âœ“"; font.pixelSize: 12; font.weight: Font.Bold; color: "#FFFFFF"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 1
                                Text { text: bundleRow.modelData.name; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.textPrimary }
                                Text { text: bundleRow.modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.textSecondary }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = Object.assign({}, wizardWin.selectedApps);
                                next[bundleRow.modelData.pkg] = !bundleRow.isChecked;
                                wizardWin.selectedApps = next;
                            }
                        }
                    }
                }
            }

            // ================================================================
            // STEP 3: Interactive 30-Second Tour
            // ================================================================
            ColumnLayout {
                visible: wizardWin.step === 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Repeater {
                    model: [
                        {
                            badge: "1 Â· Top Bar",
                            title: "Workspaces [1..4], Clock & Quick Volume",
                            desc: "Click [1]â€“[4] (or 3-finger swipe) to switch workspaces. Click the centered Clock anytime to open your Dashboard.",
                            btn: "Preview Dashboard",
                            act: "dash"
                        },
                        {
                            badge: "2 Â· Never Stuck",
                            title: "? Keybind & Mouse Cheat Sheet (Super + ?)",
                            desc: "Click the [?] button in the top-right corner or press Super + ? whenever you want a quick shortcut reminder.",
                            btn: "Preview Cheat Sheet",
                            act: "cheat"
                        },
                        {
                            badge: "3 Â· Zero-Panic Safety",
                            title: "Automatic Btrfs Rollbacks & 1-Click UI Reset",
                            desc: "Every update saves a bootable GRUB snapshot. Use Control Center -> Safety anytime for Safe Updates or 1-Click Config Reset.",
                            btn: "Open Safety Tab",
                            act: "safety"
                        }
                    ]

                    Rectangle {
                        id: tourCard
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 86
                        radius: 11
                        color: Theme.cardSurface
                        border.width: 1; border.color: Theme.borderGlass

                        RowLayout {
                            anchors { fill: parent; margins: 12 }
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 3
                                Text { text: tourCard.modelData.badge + "  â€”  " + tourCard.modelData.title; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.accentBright }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: tourCard.modelData.desc; font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary }
                            }

                            Rectangle {
                                implicitWidth: tourBtnLbl.implicitWidth + 18
                                implicitHeight: 30; radius: 7
                                color: Qt.rgba(1, 1, 1, 0.08)
                                border.width: 1; border.color: Theme.borderGlass
                                Text { id: tourBtnLbl; anchors.centerIn: parent; text: tourCard.modelData.btn; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.textPrimary }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        wizardWin.finishOnboarding();
                                        if (tourCard.modelData.act === "dash") ShellState.toggleControlCenter(0);
                                        else if (tourCard.modelData.act === "safety") ShellState.toggleControlCenter(1);
                                        else if (tourCard.modelData.act === "cheat") ShellState.toggleCheatSheet();
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Footer Navigation Buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    implicitWidth: 88; implicitHeight: 34; radius: 8
                    color: Qt.rgba(1, 1, 1, 0.05)
                    border.width: 1; border.color: Theme.borderGlass
                    Text {
                        anchors.centerIn: parent
                        text: wizardWin.step === 0 ? "Skip Setup" : "â† Back"
                        font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (wizardWin.step === 0) ShellState.completeWelcomeWizard([]);
                            else wizardWin.step -= 1;
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: wizardWin.step === 2 ? 170 : 114
                    implicitHeight: 34; radius: 8
                    color: Theme.accent
                    border.width: 1; border.color: Theme.accentBright
                    Text {
                        anchors.centerIn: parent
                        text: wizardWin.step === 2 ? "Finish & Launch Omi âœ“" : "Continue â†’"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Bold; color: "#FFFFFF"
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (wizardWin.step < 2) wizardWin.step += 1;
                            else wizardWin.finishOnboarding();
                        }
                    }
                }
            }
        }
    }
}

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// ============================================================================
// Omi OS — Fedora-Style 3-Step Visual Installer (InstallWizard.qml)
//   Step 1: Install Alongside Windows (Recommended) vs Erase Disk
//   Step 2: Account, Password, Timezone & Keyboard (single clean screen)
//   Step 3: Safety Summary & 1-Click Install (Btrfs + GRUB + Discover/Flathub)
// ============================================================================
PanelWindow {
    id: instWin
    visible: ShellState.installerOpen

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omi-installer"
    WlrLayershell.keyboardFocus: ShellState.installerOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Qt.rgba(5 / 255, 7 / 255, 11 / 255, 0.64)

    property int step: 0
    property string installMode: "dualboot"   // "dualboot" | "wipe"
    property var disks: []
    property var partitions: []
    property string selectedDisk: ""
    property string selectedPart: ""
    property string detectedEfi: ""
    property string username: "omi"
    property string hostname: "omi-pc"
    property string password: ""
    property string password2: ""
    property string timezone: "Europe/Bucharest"
    property string keymap: "us"
    property string errMsg: ""

    Process {
        id: diskProc
        command: ["sh", "-c", "lsblk -d -n -p -o NAME,SIZE,MODEL | grep -Ev 'loop|sr[0-9]|rom'"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const m = lines[i].trim().match(/^(\S+)\s+(\S+)\s*(.*)$/);
                    if (m) out.push({ dev: m[1], size: m[2], model: m[3] || "Disk" });
                }
                instWin.disks = out;
                if (out.length > 0 && !instWin.selectedDisk) instWin.selectedDisk = out[0].dev;
            }
        }
    }

    Process {
        id: partProc
        command: ["sh", "-c", "lsblk -n -p -P -o NAME,SIZE,FSTYPE,LABEL,PARTTYPE,TYPE | grep 'TYPE=\"part\"' | grep -Ev 'loop|sr[0-9]|rom'"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                const parts = [];
                let efi = "";
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (!line) continue;
                    const pick = function(k) {
                        const m = line.match(new RegExp(k + '="([^"]*)"'));
                        return m ? m[1] : "";
                    };
                    const dev = pick("NAME");
                    const size = pick("SIZE");
                    const fstype = pick("FSTYPE") || "unformatted";
                    const label = pick("LABEL");
                    const ptype = pick("PARTTYPE").toLowerCase();
                    if (!dev) continue;
                    if (ptype === "c12a7328-f81f-11d2-ba4b-00a0c93ec93b") {
                        if (!efi) efi = dev;
                        continue;
                    }
                    if (ptype === "e3c9e316-0b5c-4db8-817d-f92df00215ae") continue;
                    parts.push({ dev: dev, size: size, fstype: fstype, label: label || "Partition" });
                }
                instWin.detectedEfi = efi;
                instWin.partitions = parts;
                if (parts.length > 0 && !instWin.selectedPart) instWin.selectedPart = parts[parts.length - 1].dev;
                if (!efi && parts.length === 0) instWin.installMode = "wipe";
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            step = 0;
            errMsg = "";
            if (!diskProc.running) diskProc.running = true;
            if (!partProc.running) partProc.running = true;
        }
    }

    function launchInstall() {
        const safeUser = username.trim().toLowerCase().replace(/[^a-z0-9_-]/g, "");
        const safeHost = hostname.trim().replace(/[^a-zA-Z0-9-]/g, "") || "omi-pc";
        const safeTz = timezone.replace(/[^a-zA-Z0-9_\/+-]/g, "") || "UTC";
        const safeKb = keymap.replace(/[^a-zA-Z0-9_-]/g, "") || "us";
        const safePass = password.replace(/'/g, "'\\''");

        ShellState.installerOpen = false;
        const targetArgs = installMode === "dualboot"
            ? "--mode dualboot --root-part '" + selectedPart + "' --efi-part '" + detectedEfi + "'"
            : "--mode wipe --disk '" + selectedDisk + "'";
        const cmd = "umask 077; printf '%s' '" + safePass + "' > /tmp/omi-inst-pass; " +
                    "sudo omi-install --yes " + targetArgs + " --user '" + safeUser +
                    "' --hostname '" + safeHost + "' --tz '" + safeTz + "' --kb '" + safeKb +
                    "' --pass-file /tmp/omi-inst-pass";
        Quickshell.execDetached(["kitty", "--title", "Installing Omi OS", "-e", "sh", "-c", cmd]);
    }

    Rectangle {
        anchors.centerIn: parent
        width: 620
        height: 490
        radius: 16
        color: Qt.rgba(22 / 255, 25 / 255, 32 / 255, 0.95)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        ColumnLayout {
            anchors { fill: parent; margins: 24 }
            spacing: 14

            // Header + Progress Pills
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 3
                    Text { text: "Install Omi OS"; font.family: Theme.fontFamily; font.pixelSize: 18; font.weight: Font.Bold; color: Theme.textPrimary }
                    Text {
                        text: instWin.step === 0 ? "Step 1 of 3 — Choose where to install Omi OS"
                            : instWin.step === 1 ? "Step 2 of 3 — Create your account & region"
                            : "Step 3 of 3 — Review & start installation"
                        font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.textSecondary
                    }
                }
                Rectangle {
                    width: 28; height: 28; radius: 8; color: Theme.pillSurface
                    Text { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; color: Theme.textSecondary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.installerOpen = false }
                }
            }

            // Fedora-style step bar
            RowLayout {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        Layout.fillWidth: true; implicitHeight: 4; radius: 2
                        color: index <= instWin.step ? Theme.accentBright : Qt.rgba(1, 1, 1, 0.12)
                    }
                }
            }

            // STEP 0: Visual Install Mode Cards + Target Picker
            ColumnLayout {
                visible: instWin.step === 0
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10

                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 70; radius: 10
                        color: instWin.installMode === "dualboot" ? Qt.rgba(224/255,90/255,54/255,0.20) : Theme.cardSurface
                        border.width: 1; border.color: instWin.installMode === "dualboot" ? Theme.accentBright : Theme.borderGlass
                        ColumnLayout {
                            anchors { fill: parent; margins: 10 } spacing: 2
                            Text { text: "Install Alongside Windows"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.textPrimary }
                            Text { text: "Keep Windows & files · Format 1 partition"; font.pixelSize: 11; color: "#56D39A" }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { instWin.errMsg = ""; instWin.installMode = "dualboot"; } }
                    }
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 70; radius: 10
                        color: instWin.installMode === "wipe" ? Qt.rgba(224/255,90/255,54/255,0.20) : Theme.cardSurface
                        border.width: 1; border.color: instWin.installMode === "wipe" ? Theme.accentBright : Theme.borderGlass
                        ColumnLayout {
                            anchors { fill: parent; margins: 10 } spacing: 2
                            Text { text: "Erase Disk & Install"; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.textPrimary }
                            Text { text: "Dedicated drive or clean VM"; font.pixelSize: 11; color: "#F2B866" }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { instWin.errMsg = ""; instWin.installMode = "wipe"; } }
                    }
                }

                // Dual-Boot Partition List
                ColumnLayout {
                    visible: instWin.installMode === "dualboot"
                    Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6
                    Text {
                        text: instWin.detectedEfi
                              ? "Pick the partition for Omi OS (EFI " + instWin.detectedEfi + " & other partitions stay untouched):"
                              : "No UEFI partition found — switch to Erase Disk for a blank drive/VM."
                        font.pixelSize: 11; color: instWin.detectedEfi ? "#56D39A" : "#F2B866"; wrapMode: Text.WordWrap; Layout.fillWidth: true
                    }
                    Repeater {
                        model: instWin.partitions
                        Rectangle {
                            id: pRow; required property var modelData
                            readonly property bool sel: instWin.selectedPart === modelData.dev
                            Layout.fillWidth: true; implicitHeight: 42; radius: 9
                            color: sel ? Qt.rgba(224/255,90/255,54/255,0.18) : Theme.cardSurface
                            border.width: 1; border.color: sel ? Theme.accentBright : Theme.borderGlass
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                Text { text: pRow.modelData.dev + "  —  " + pRow.modelData.label + " (" + pRow.modelData.fstype + ")"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary; Layout.fillWidth: true; elide: Text.ElideRight }
                                Text { text: pRow.modelData.size; font.family: Theme.monoFont; font.pixelSize: 12; color: Theme.accentBright }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: instWin.selectedPart = pRow.modelData.dev }
                        }
                    }
                }

                // Whole-Disk Wipe List
                ColumnLayout {
                    visible: instWin.installMode === "wipe"
                    Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6
                    Text { text: "Select drive (ALL partitions & data on this drive will be erased):"; font.pixelSize: 11; color: "#F2B866" }
                    Repeater {
                        model: instWin.disks
                        Rectangle {
                            id: dRow; required property var modelData
                            readonly property bool sel: instWin.selectedDisk === modelData.dev
                            Layout.fillWidth: true; implicitHeight: 44; radius: 9
                            color: sel ? Qt.rgba(224/255,90/255,54/255,0.18) : Theme.cardSurface
                            border.width: 1; border.color: sel ? Theme.accentBright : Theme.borderGlass
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                Text { text: dRow.modelData.dev + "  —  " + dRow.modelData.model; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.textPrimary; Layout.fillWidth: true }
                                Text { text: dRow.modelData.size; font.family: Theme.monoFont; font.pixelSize: 12; color: Theme.accentBright }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: instWin.selectedDisk = dRow.modelData.dev }
                        }
                    }
                }
            }

            // STEP 1: Account + Region (combined single screen)
            ColumnLayout {
                visible: instWin.step === 1
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 8
                Text { text: "Username & Computer Name"; font.pixelSize: 11; color: Theme.textSecondary }
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Rectangle { Layout.fillWidth: true; implicitHeight: 36; radius: 8; color: Theme.base; border.width: 1; border.color: Theme.borderGlass
                        TextInput { anchors { fill: parent; margins: 9 } text: instWin.username; color: Theme.textPrimary; onTextChanged: instWin.username = text }
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 36; radius: 8; color: Theme.base; border.width: 1; border.color: Theme.borderGlass
                        TextInput { anchors { fill: parent; margins: 9 } text: instWin.hostname; color: Theme.textPrimary; onTextChanged: instWin.hostname = text }
                    }
                }
                Text { text: "Login & Admin Password"; font.pixelSize: 11; color: Theme.textSecondary }
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Rectangle { Layout.fillWidth: true; implicitHeight: 36; radius: 8; color: Theme.base; border.width: 1; border.color: Theme.borderGlass
                        TextInput { anchors { fill: parent; margins: 9 } echoMode: TextInput.Password; color: Theme.textPrimary; onTextChanged: instWin.password = text }
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 36; radius: 8; color: Theme.base; border.width: 1; border.color: Theme.borderGlass
                        TextInput { anchors { fill: parent; margins: 9 } echoMode: TextInput.Password; color: Theme.textPrimary; onTextChanged: instWin.password2 = text }
                    }
                }
                Text { text: "Timezone"; font.pixelSize: 11; color: Theme.textSecondary }
                GridLayout {
                    Layout.fillWidth: true; columns: 3; rowSpacing: 6; columnSpacing: 6
                    Repeater {
                        model: ["Europe/Bucharest", "UTC", "Europe/London", "Europe/Berlin", "America/New_York", "America/Los_Angeles"]
                        Rectangle {
                            id: tzBtn; required property string modelData
                            Layout.fillWidth: true; implicitHeight: 30; radius: 7
                            color: instWin.timezone === modelData ? Theme.accent : Theme.cardSurface
                            Text { anchors.centerIn: parent; text: tzBtn.modelData; font.pixelSize: 11; color: "#FFFFFF" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: instWin.timezone = tzBtn.modelData }
                        }
                    }
                }
                Text { text: "Keyboard Layout"; font.pixelSize: 11; color: Theme.textSecondary }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Repeater {
                        model: ["us", "ro", "uk", "de", "fr", "es"]
                        Rectangle {
                            id: kbBtn; required property string modelData
                            Layout.fillWidth: true; implicitHeight: 30; radius: 7
                            color: instWin.keymap === modelData ? Theme.accent : Theme.cardSurface
                            Text { anchors.centerIn: parent; text: kbBtn.modelData.toUpperCase(); font.pixelSize: 11; font.weight: Font.Bold; color: "#FFFFFF" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: instWin.keymap = kbBtn.modelData }
                        }
                    }
                }
            }

            // STEP 2: Summary & 1-Click Install
            ColumnLayout {
                visible: instWin.step === 2
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 10
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 12; color: Theme.cardSurface; border.width: 1; border.color: Theme.borderGlass
                    ColumnLayout {
                        anchors { fill: parent; margins: 16 } spacing: 8
                        Text { text: "Ready to Install Omi OS"; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.accentBright }
                        Text {
                            text: instWin.installMode === "dualboot"
                                  ? "• Dual-Boot: ONLY " + instWin.selectedPart + " formatted (EFI " + instWin.detectedEfi + " & Windows kept)"
                                  : "• Erase Disk: " + instWin.selectedDisk + " (entire drive formatted)"
                            font.pixelSize: 12; color: Theme.textPrimary; wrapMode: Text.WordWrap; Layout.fillWidth: true
                        }
                        Text { text: "• Filesystem: Btrfs (@, @home, @snapshots) + Clean GRUB Menu (Omi OS + Windows)"; font.pixelSize: 12; color: Theme.textPrimary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Text { text: "• Built-in Apps: Graphical App Store (Discover + Flathub), Dolphin, Firefox, Kitty, 1-Click Sync & Repair"; font.pixelSize: 12; color: Theme.textPrimary; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Text { text: "• Account: " + instWin.username + "@" + instWin.hostname + " · " + instWin.timezone + " (" + instWin.keymap.toUpperCase() + ")"; font.pixelSize: 12; color: Theme.textPrimary }
                    }
                }
            }

            Text { visible: instWin.errMsg.length > 0; text: instWin.errMsg; font.pixelSize: 12; color: "#FF6B6B" }

            // Footer Buttons
            RowLayout {
                Layout.fillWidth: true
                Rectangle {
                    visible: instWin.step > 0
                    implicitWidth: 92; implicitHeight: 36; radius: 8; color: Theme.pillSurface
                    Text { anchors.centerIn: parent; text: "← Back"; font.pixelSize: 12; color: Theme.textPrimary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { instWin.errMsg = ""; instWin.step -= 1; } }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    implicitWidth: instWin.step === 2 ? 174 : 118; implicitHeight: 36; radius: 8; color: Theme.accent
                    Text { anchors.centerIn: parent; text: instWin.step === 2 ? "Install Omi OS Now" : "Continue →"; font.pixelSize: 12; font.weight: Font.Bold; color: "#FFFFFF" }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            instWin.errMsg = "";
                            if (instWin.step === 0) {
                                if (instWin.installMode === "dualboot" && (!instWin.selectedPart || !instWin.detectedEfi)) {
                                    instWin.errMsg = "Select a partition with an existing UEFI partition, or pick Erase Disk.";
                                    return;
                                }
                                if (instWin.installMode === "wipe" && !instWin.selectedDisk) {
                                    instWin.errMsg = "Select a target drive first.";
                                    return;
                                }
                            }
                            if (instWin.step === 1 && (!instWin.password || instWin.password !== instWin.password2)) {
                                instWin.errMsg = "Enter and confirm a matching password.";
                                return;
                            }
                            if (instWin.step < 2) instWin.step += 1;
                            else instWin.launchInstall();
                        }
                    }
                }
            }
        }
    }
}

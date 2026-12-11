import Quickshell
import QtQuick

// ============================================================================
// Omi OS — Quickshell Root Entry Point (shell.qml)
// Instantiates DesktopSurface, Widgets, TopBar, Dock, Overlays & WelcomeWizard
// ============================================================================
ShellRoot {
    id: root

    DesktopSurface {}
    Widgets {}
    TopBar {}
    Dock {}
    Launcher {}
    ControlCenter {}
    ClipboardPopup {}
    TaskManager {}
    CheatSheet {}
    AppUninstaller {}
    InstallWizard {}
    WelcomeWizard {}
}

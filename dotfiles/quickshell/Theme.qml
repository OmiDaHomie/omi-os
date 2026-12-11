pragma Singleton

import Quickshell
import QtQuick

// ============================================================================
// Omi OS — Design System & Live Customizable Theme Singleton
// Live-reactive tokens controlled by ControlCenter ("Hyprland Studio")
// ============================================================================
Singleton {
    id: theme

    property bool darkMode: true
    property int customRounding: 14
    property string accentPrimaryHex: "#E05A36"
    property string accentBrightHex: "#FF6B4A"

    // Core Surfaces
    readonly property color base: darkMode ? "#0F1116" : "#EEF1F7"
    readonly property color glass: darkMode ? Qt.rgba(0x18 / 255, 0x1B / 255, 0x22 / 255, 0.80)
                                            : Qt.rgba(0xFA / 255, 0xFB / 255, 0xFE / 255, 0.84)
    readonly property color glassSolid: darkMode ? "#181B22" : "#FFFFFF"
    readonly property color cardSurface: darkMode ? Qt.rgba(0x20 / 255, 0x24 / 255, 0x2E / 255, 0.76)
                                                  : Qt.rgba(0xE4 / 255, 0xE8 / 255, 0xF2 / 255, 0.80)
    readonly property color pillSurface: darkMode ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.05)
    readonly property color pillHover: darkMode ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.09)
    readonly property color pillActive: darkMode ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.13)

    // Dynamic Accents (Coral default, live-switchable in Hyprland Studio)
    readonly property color accent: accentPrimaryHex
    readonly property color accentBright: accentBrightHex
    readonly property color accentSoft: Qt.rgba(accentBright.r, accentBright.g, accentBright.b, 0.16)
    readonly property color accentText: "#FFFFFF"

    // Borders (1px solid rgba(255,255,255,0.08) in dark mode)
    readonly property color borderGlass: darkMode ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color borderAccent: Qt.rgba(accentBright.r, accentBright.g, accentBright.b, 0.45)

    // Typography Colors
    readonly property color textPrimary: darkMode ? "#ECEFF6" : "#151821"
    readonly property color textSecondary: darkMode ? "#A3ABC0" : "#4A5268"
    readonly property color textMuted: darkMode ? "#6E768C" : "#7A8299"

    // Semantic Indicators
    readonly property color success: "#56D39A"
    readonly property color warning: "#F2B866"
    readonly property color danger: "#FF5C5C"

    // Live-Customizable Geometry & Typography Metrics
    readonly property int radiusLarge: customRounding
    readonly property int radiusMedium: Math.max(0, Math.min(10, customRounding))
    readonly property int radiusSmall: Math.max(0, Math.min(8, customRounding))
    readonly property int borderWidth: 1

    readonly property string fontFamily: "Inter"
    readonly property string monoFont: "JetBrainsMono Nerd Font"
}

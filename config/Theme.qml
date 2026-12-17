pragma Singleton

import Quickshell
import QtQuick

// Shared design tokens for every Quickshell surface (bar, lock, osd, ...).
// Palette: Material Ocean / Nord from kitty.conf; glass surfaces from
// waybar + swaync + swayosd (black at 80-92% with 16px rounding).
Singleton {
    id: root

    // Palette - Material Ocean / Nord (kitty.conf)
    readonly property color black: "#000000"
    readonly property color surface: "#3B4252"
    readonly property color surfaceAlt: "#4C566A"
    readonly property color text: "#D8DEE9"
    readonly property color textBright: "#FFFFFF"
    readonly property color textSecondary: "#8792A6"
    readonly property color accent: "#88C0D0"
    readonly property color accentSecondary: "#81A1C1"
    readonly property color green: "#A3BE8C"
    readonly property color yellow: "#EBCB8B"
    readonly property color red: "#BF616A"
    readonly property color magenta: "#B48EAD"
    readonly property color urgent: "#EB4D4B"

    // Glass surfaces and interaction states
    readonly property color pillBackground: "#CC000000" // rgba(0, 0, 0, 0.8)
    readonly property color cardBackground: "#EB000000" // rgba(0, 0, 0, 0.92)
    readonly property color cardBorder: "#14D8DEE9" // rgba(216, 222, 233, 0.08)
    readonly property color activeWorkspaceBackground: "#33FFFFFF" // rgba(255, 255, 255, 0.2)
    readonly property color hoverBackground: "#1288C0D0" // rgba(136, 192, 208, 0.07)
    readonly property color badgeBackground: "#88C0D0"
    readonly property color badgeForeground: "#000000"
    readonly property color underline: "#FFFFFF"

    // Shape
    readonly property int radius: 16
    readonly property int cardRadius: 16
    readonly property int borderWidth: 1
    readonly property int underlineHeight: 3
    readonly property real boundaryStrokeWidth: 1.5
    readonly property real boundaryOpacity: 0.5

    // Typography
    readonly property string fontFamily: "FiraCode Nerd Font"
    readonly property int fontSize: 13
    readonly property int fontSizeSmall: 10
    readonly property int fontSizeBadge: 9

    // Motion
    readonly property int fastDuration: 160
    readonly property int easingType: Easing.OutCubic
}

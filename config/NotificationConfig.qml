pragma Singleton

import Quickshell

Singleton {
    // Floating popup stack (top-right, below the top bar).
    readonly property int popupWidth: 372
    readonly property int popupGap: 10
    readonly property int maxVisiblePopups: 4
    readonly property int popupTopOffset: 42
    readonly property int popupRightMargin: 16
    readonly property int popupPadding: 16
    readonly property int popupIconSize: 34

    // Notification Center geometry. The panel height is derived from its real
    // content and clamped to the adaptive maximum; it never becomes a tall
    // empty container.
    readonly property int centerWidth: 420
    readonly property real centerMaxHeightRatio: 0.67
    readonly property int centerTopOffset: 42
    readonly property int centerRightMargin: 16
    readonly property int centerPadding: 18
    readonly property int centerSpacing: 12
    readonly property int centerHeaderHeight: 40
    readonly property int centerEmptyBodyHeight: 144
    readonly property int centerIconSize: 34
    readonly property int centerMaxImageHeight: 148
    readonly property int popupMaxImageHeight: 112
    readonly property int historyLimit: 80
}

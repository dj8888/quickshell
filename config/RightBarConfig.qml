pragma Singleton

import Quickshell
import QtQuick

// Layout and interaction settings for the three independent right-side pills.
Singleton {
    id: root

    // Space between the Tray, System, and Power pills. Set to 0 to join them
    // into a continuous strip without changing any pill internals.
    readonly property int gutter: 6
    // Minimum clearance kept between the centered pill and the right side.
    readonly property int centerGap: 12

    readonly property int pillPaddingLeft: 10
    readonly property int pillPaddingRight: 10
    readonly property int sectionSpacing: 8

    readonly property int trayPaddingLeft: 6
    readonly property int trayPaddingRight: 6
    readonly property int trayItemWidth: 22
    readonly property int trayIconSize: 16
    readonly property int trayItemSpacing: 0
    readonly property int trayMenuWidth: 232
    readonly property int trayMenuMaxHeight: 420
    readonly property bool filterPassiveTray: true

    readonly property int powerPaddingLeft: 8
    readonly property int powerPaddingRight: 4
    readonly property int powerIconSize: 16
    readonly property int powerActionIconSize: 14
    readonly property int powerTextSpacing: 4
    readonly property int compactTextSize: 12
    readonly property int compactIconSize: 16
    readonly property int compactSectionInset: 7
    readonly property int compactInteractiveSideInset: 2
    readonly property int compactPassiveSideInset: 1

    // Lowest-priority section is hidden first when space is tight. The last
    // entry is also the final section kept when only one can fit.
    readonly property var systemHideOrder: [
        "powerProfile",
        "cpuTemp",
        "ram",
        "cpu",
        "brightness",
        "bluetooth",
        "microphone",
        "audio"
    ]

    // Interaction steps. Volume is kept in PipeWire's visual (cube-root)
    // domain; brightness is a normalized 0..1 ratio.
    readonly property real volumeStep: 0.05
    readonly property real maxVolume: 1.5
    readonly property real brightnessStep: 0.05
}

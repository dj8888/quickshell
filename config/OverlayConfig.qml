pragma Singleton

import Quickshell
import qs.config

// Shared sizes and motion settings for the central overlay family.
Singleton {
    readonly property int compactWidth: 196
    readonly property int compactHeight: 30
    readonly property int osdWidth: 300
    readonly property int osdHeight: 64
    readonly property int osdBarWidth: 150
    readonly property int osdIconSize: 32
    readonly property int osdPercentSize: 14
    readonly property int mediaWidth: 480
    readonly property int mediaHeight: 286
    readonly property int connectivityWidth: 680
    readonly property int connectivityHeight: 460
    readonly property int calendarWidth: 420
    readonly property int calendarHeight: 420
    readonly property int overviewWidth: 1260
    readonly property int overviewHeight: 540
    readonly property int launcherWidth: 640
    readonly property int launcherHeight: 520
    readonly property int pickerWidth: 700
    readonly property int pickerHeight: 560
    readonly property int expandDuration: 180
    readonly property int collapseDuration: 145
    readonly property int contentFadeDuration: 120
    readonly property int osdDismissDuration: 1000
    readonly property int osdCollapseDuration: 130
    // The center pill is top-aligned inside Bar's panel content. Reuse its
    // actual top margin so overlays track the pill when the bar configuration
    // changes, including when Waybar is not running.
    readonly property int anchorTop: BarConfig.topMargin
    readonly property int detailDuration: 140
    readonly property int padding: 22
    readonly property int rowHeight: 52
}

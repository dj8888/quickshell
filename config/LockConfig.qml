pragma Singleton

import Quickshell

Singleton {
    readonly property string pamService: "login"
    readonly property string wallpaperPath: Quickshell.env("HOME") + "/.config/hypr/previous_wallpaper"
    readonly property string clockFormat: "hh:mm"
    readonly property int dimOverlayAlpha: 130
    readonly property int feedbackDuration: 2200
    readonly property int authenticationTimeout: 30000

    // Lock screen layout
    readonly property int clockSize: 104
    readonly property int dateSize: 19
    readonly property int secondarySize: 14
    readonly property int authPanelWidth: 400
    readonly property int authPanelRadius: 16

    // Optional lock-screen Now Playing (reuses MediaService, no duplicate MPRIS).
    readonly property bool showNowPlaying: true
    readonly property int nowPlayingWidth: 400
    readonly property int nowPlayingArtSize: 100
}

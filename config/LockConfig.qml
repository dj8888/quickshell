pragma Singleton

import Quickshell

Singleton {
    readonly property string pamService: "login"
    readonly property string wallpaperPath: Quickshell.env("HOME") + "/.config/hypr/previous_wallpaper"
    readonly property string clockFormat: "hh:mm"
    readonly property int dimOverlayAlpha: 175
    readonly property int feedbackDuration: 2200
    readonly property int authenticationTimeout: 30000
}

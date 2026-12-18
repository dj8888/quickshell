import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

PanelWindow {
    id: host
    anchors { top: true; left: true; right: true; bottom: true }
    margins { top: 0; left: 0; right: 0; bottom: 0 }
    color: "transparent"
    // The right-anchored power overlay has its own host window and must not
    // activate this fullscreen center overlay.
    readonly property bool rightMode: OverlayManager.rightModuleMode
    readonly property bool centerOverlayActive: OverlayManager.mode !== "closed" && !rightMode
    visible: centerOverlayActive || AudioService.osdVisible || osdCollapsing
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: centerOverlayActive
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: centerOverlayActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property bool osdCollapsing: false
    property bool osdContentReady: false
    readonly property bool osdSurface: OverlayManager.mode === "closed" && (AudioService.osdVisible || osdCollapsing)
    property int targetWidth: osdSurface ? OverlayConfig.osdWidth : widthForMode(OverlayManager.mode)
    property int targetHeight: osdSurface ? OverlayConfig.osdHeight : heightForMode(OverlayManager.mode)
    property int compactWidth: OverlayConfig.compactWidth
    property int contentPadding: osdSurface ? 0 : Math.min(OverlayConfig.padding, Math.max(0, (surface.height - 2) / 2))
    property int collapseDelay: OverlayConfig.collapseDuration + 20

    Connections {
        target: AudioService
        function onOsdVisibleChanged() {
            if (OverlayManager.mode !== "closed") return;
            if (AudioService.osdVisible) {
                host.osdCollapsing = false;
                host.osdContentReady = false;
                osdCloseAnimation.stop();
                osdContentDelay.restart();
            } else {
                host.osdContentReady = false;
                host.osdCollapsing = true;
                osdContentDelay.stop();
                osdCloseAnimation.restart();
            }
        }
    }
    Connections {
        target: OverlayManager
        function onModeChanged() {
            if (OverlayManager.mode !== "closed") {
                AudioService.dismiss();
                host.osdCollapsing = false;
                host.osdContentReady = false;
                osdContentDelay.stop();
                osdCloseAnimation.stop();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        opacity: 0.0
        MouseArea {
            anchors.fill: parent
            enabled: host.centerOverlayActive
            onClicked: function(mouse) {
                const p = mapToItem(surface, mouse.x, mouse.y);
                if (p.x < 0 || p.x > surface.width || p.y < 0 || p.y > surface.height)
                    OverlayManager.close();
            }
        }
    }

    MorphingPanel {
        id: surface
        compactWidth: host.compactWidth
        compactHeight: OverlayConfig.compactHeight
        targetWidth: host.targetWidth
        targetHeight: host.targetHeight
        collapsing: (OverlayManager.closing && !host.rightMode) || host.osdCollapsing
        x: (host.width - width) / 2
        y: osdSurface ? BarConfig.topMargin : OverlayConfig.anchorTop

        Loader {
            id: content
            anchors.fill: parent
            anchors.margins: host.contentPadding
            opacity: host.osdSurface
                ? (host.osdContentReady && !host.osdCollapsing ? 1 : 0)
                : ((OverlayManager.closing && !host.rightMode) ? 0 : 1)
            visible: host.osdSurface || surface.height > 90
            active: host.centerOverlayActive || host.osdSurface
            sourceComponent: componentForMode(host.osdSurface ? "osd" : OverlayManager.mode)
            Behavior on opacity {
                NumberAnimation { duration: OverlayConfig.contentFadeDuration; easing.type: Easing.OutCubic }
            }
        }
    }

    Timer {
        id: closeAnimation
        interval: host.collapseDelay
        running: OverlayManager.closing && !host.rightMode
        onTriggered: OverlayManager.finishClose()
    }
    Timer {
        id: osdCloseAnimation
        interval: OverlayConfig.osdCollapseDuration
        onTriggered: host.osdCollapsing = false
    }
    Timer {
        id: osdContentDelay
        interval: 45
        onTriggered: host.osdContentReady = true
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: host.centerOverlayActive
        onActivated: OverlayManager.close()
    }

    IpcHandler {
        target: "center"
        function open(mode: string): void { OverlayManager.open(mode); }
        function close(): void { OverlayManager.close(); }
        function notifyVolume(): void { AudioService.showCurrentVolume(); }
        function notifyBrightness(level: real): void { AudioService.notifyBrightness(level); }
        function notifyKeyboardBrightness(level: real): void { AudioService.notifyKeyboardBrightness(level); }
        function adjustVolume(delta: real): void { AudioService.adjustOutputAndPresent(delta); }
        function toggleVolumeMute(): void { AudioService.toggleOutputMuteAndPresent(); }
        function adjustBrightness(delta: real): void { AudioService.adjustDisplayBrightness(delta); }
        function adjustKeyboardBrightness(delta: real): void { AudioService.adjustKeyboardBrightness(delta); }
        function toggle(mode: string): void {
            if (OverlayManager.mode === mode) OverlayManager.close();
            else OverlayManager.open(mode);
        }
    }

    Component { id: mediaComponent; MediaPanel {} }
    Component { id: connectivityComponent; ConnectivityPanel {} }
    Component { id: calendarComponent; CalendarPanel {} }
    Component { id: overviewComponent; ControlCenter {} }
    Component { id: applicationsComponent; ApplicationLauncher {} }
    Component { id: clipboardComponent; ClipboardPicker {} }
    Component { id: emojiComponent; EmojiPicker {} }
    Component { id: wallpapersComponent; WallpaperPicker {} }
    Component { id: osdComponent; CenterOSD {} }

    function componentForMode(mode) {
        switch (mode) {
        case "osd": return osdComponent;
        case "media": return mediaComponent;
        case "connectivity": return connectivityComponent;
        case "calendar": return calendarComponent;
        case "overview": return overviewComponent;
        case "applications": return applicationsComponent;
        case "clipboard": return clipboardComponent;
        case "emoji": return emojiComponent;
        case "wallpapers": return wallpapersComponent;
        default: return null;
        }
    }
    function widthForMode(mode) {
        let requested = OverlayConfig.compactWidth;
        if (mode === "media") requested = OverlayConfig.mediaWidth;
        else if (mode === "connectivity") requested = OverlayConfig.connectivityWidth;
        else if (mode === "calendar") requested = OverlayConfig.calendarWidth;
        else if (mode === "overview") requested = OverlayConfig.overviewWidth;
        else if (mode === "applications") requested = OverlayConfig.launcherWidth;
        else if (mode === "clipboard" || mode === "emoji" || mode === "wallpapers") requested = OverlayConfig.pickerWidth;
        return Math.min(requested, Math.max(OverlayConfig.compactWidth, width - 24));
    }
    function heightForMode(mode) {
        let requested = OverlayConfig.compactHeight;
        if (mode === "media") requested = OverlayConfig.mediaHeight;
        else if (mode === "connectivity") requested = OverlayConfig.connectivityHeight;
        else if (mode === "calendar") requested = OverlayConfig.calendarHeight;
        else if (mode === "overview") requested = OverlayConfig.overviewHeight;
        else if (mode === "applications") requested = OverlayConfig.launcherHeight;
        else if (mode === "clipboard" || mode === "emoji" || mode === "wallpapers") requested = OverlayConfig.pickerHeight;
        return Math.min(requested, Math.max(OverlayConfig.compactHeight, height - OverlayConfig.anchorTop - 16));
    }
}

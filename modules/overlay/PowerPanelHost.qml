import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services

// Single non-fullscreen host for right-bar panels. The session menu morphs
// from Power; battery and profile details open below the bar as static cards.
// HyprlandFocusGrab supplies outside-click dismissal without a fullscreen
// backdrop; Escape is handled explicitly.
PanelWindow {
    id: host

    property int compactWidth: 58
    property int compactHeight: BarConfig.height
    property real profileAnchorRightOffset: 112
    property real profileCompactWidth: 28

    readonly property bool rightMode: isRightMode(OverlayManager.mode)
    readonly property bool open: rightMode && !OverlayManager.closing
    readonly property real panelWidth: {
        const requested = OverlayManager.mode === "battery"
            ? OverlayConfig.batteryWidth
            : OverlayManager.mode === "powerProfile" ? OverlayConfig.profileWidth
            : OverlayConfig.powerWidth;
        const rightInset = OverlayManager.mode === "powerProfile"
            ? profileAnchorRightOffset : BarConfig.sideMargin;
        const screenWidth = screen ? screen.width : 1920;
        const available = Math.max(compactAnchorWidth, screenWidth - rightInset - BarConfig.sideMargin);
        return Math.min(requested, available);
    }
    readonly property real compactAnchorWidth: OverlayManager.mode === "powerProfile"
        ? profileCompactWidth : compactWidth
    readonly property bool sessionMode: OverlayManager.mode === "power"
    readonly property real hostWidth: rightMode ? panelWidth : compactAnchorWidth
    readonly property real hostHeight: rightMode ? expandedHeight : compactHeight
    readonly property real maxPanelHeight: Math.max(150,
        (screen ? screen.height : 900) - BarConfig.topMargin
            - (sessionMode ? 0 : BarConfig.height + OverlayConfig.rightPanelGap) - 16)
    readonly property real expandedHeight: {
        if (OverlayManager.mode === "power") {
            if (PowerService.pendingActionDetails !== null)
                return Math.min(maxPanelHeight, OverlayConfig.powerConfirmHeight);
            const actionCount = PowerService.sessionActions.length;
            const contentWidth = panelWidth - 36;
            const columns = contentWidth >= actionCount * 72 + Math.max(0, actionCount - 1) * 8
                ? Math.max(1, actionCount) : 3;
            const rows = Math.ceil(actionCount / columns);
            const actionHeight = rows * 76 + Math.max(0, rows - 1) * 8;
            return Math.min(maxPanelHeight, Math.max(OverlayConfig.powerHeight,
                36 + 28 + 15 + actionHeight));
        }
        const requested = OverlayManager.mode === "battery"
            ? OverlayConfig.batteryHeight
            : OverlayManager.mode === "powerProfile" ? OverlayConfig.profileHeight
            : OverlayConfig.powerHeight;
        return Math.max(150, Math.min(requested, maxPanelHeight));
    }

    anchors {
        top: true
        right: true
    }
    margins {
        top: BarConfig.topMargin + (OverlayManager.mode === "power"
            ? 0 : BarConfig.height + OverlayConfig.rightPanelGap)
        right: OverlayManager.mode === "powerProfile"
            ? profileAnchorRightOffset
            : BarConfig.sideMargin
    }

    // Keep the Wayland layer surface fixed while its child morphs. Resizing
    // the layer window every animation frame causes visible compositor jitter.
    implicitWidth: hostWidth
    implicitHeight: hostHeight
    color: "transparent"
    visible: rightMode
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: rightMode
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: rightMode
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        z: 0
        acceptedButtons: Qt.LeftButton
        onClicked: function(mouse) {
            const target = OverlayManager.mode === "power" ? surface : detailSurface;
            const point = mapToItem(target, mouse.x, mouse.y);
            if (point.x < 0 || point.x > target.width
                || point.y < 0 || point.y > target.height)
                OverlayManager.close();
        }
    }

    MorphingPanel {
        id: surface
        visible: OverlayManager.mode === "power"
        x: host.width - width
        y: 0
        z: 1
        compactWidth: host.compactAnchorWidth
        compactHeight: host.compactHeight
        targetWidth: host.sessionMode && host.open ? host.panelWidth : host.compactWidth
        targetHeight: host.sessionMode && host.open ? host.expandedHeight : host.compactHeight
        collapsing: !host.sessionMode || !host.open
        animateSurfaceColor: true
        expandedSurfaceColor: Theme.overlaySurface

        Loader {
            id: contentLoader
            anchors.fill: parent
            active: OverlayManager.mode === "power"
            opacity: host.open ? 1 : 0
            visible: active && surface.height > 80
            sourceComponent: componentForMode(OverlayManager.mode)

            Behavior on opacity {
                NumberAnimation {
                    duration: OverlayConfig.contentFadeDuration
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Rectangle {
        id: detailSurface
        visible: host.rightMode && OverlayManager.mode !== "power"
        x: host.width - width
        y: 0
        z: 1
        width: host.panelWidth
        height: host.expandedHeight
        radius: Theme.overlayRadius
        color: Theme.overlaySurface
        border.width: 1
        border.color: Theme.overlayBorder
        opacity: host.open ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: OverlayConfig.contentFadeDuration
                easing.type: Easing.OutCubic
            }
        }

        Loader {
            anchors.fill: parent
            active: host.rightMode && OverlayManager.mode !== "power"
            sourceComponent: componentForMode(OverlayManager.mode)
        }
    }

    Component {
        id: sessionComponent
        SessionMenu {}
    }
    Component {
        id: batteryComponent
        BatteryPanel {}
    }
    Component {
        id: profileComponent
        ProfilePanel {}
    }

    HyprlandFocusGrab {
        id: focusGrab
        active: host.rightMode && !OverlayManager.closing
        windows: [host]
        onCleared: {
            if (host.rightMode && !OverlayManager.closing)
                OverlayManager.close();
        }
    }

    Timer {
        id: closeAnimation
        interval: (OverlayManager.mode === "power"
            ? OverlayConfig.collapseDuration : OverlayConfig.contentFadeDuration) + 20
        running: host.rightMode && OverlayManager.closing
        onTriggered: OverlayManager.finishClose()
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: host.rightMode
        onActivated: {
            if (OverlayManager.mode === "power" && PowerService.pendingActionDetails !== null)
                PowerService.cancelPending();
            else
                OverlayManager.close();
        }
    }

    IpcHandler {
        target: "right"
        function toggle(mode: string): void {
            if (mode !== "power" && mode !== "battery" && mode !== "powerProfile")
                return;
            if (OverlayManager.mode === mode)
                OverlayManager.close();
            else
                OverlayManager.open(mode);
        }
    }

    function isRightMode(mode) {
        return mode === "power" || mode === "battery" || mode === "powerProfile";
    }
    function componentForMode(mode) {
        if (mode === "battery") return batteryComponent;
        if (mode === "powerProfile") return profileComponent;
        return sessionComponent;
    }
}

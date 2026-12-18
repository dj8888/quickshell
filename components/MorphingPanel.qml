import QtQuick
import qs.config

Rectangle {
    id: root

    property int targetWidth: 420
    property int targetHeight: 300
    property int compactWidth: 196
    property int compactHeight: 30
    property bool collapsing: false

    width: collapsing ? compactWidth : targetWidth
    height: collapsing ? compactHeight : targetHeight
    radius: Math.min(height / 2, Theme.overlayRadius)
    color: height <= compactHeight + 8 ? Theme.pillBackground : Theme.overlaySurface
    border.width: 1
    border.color: height <= compactHeight + 8 ? "transparent" : Theme.overlayBorder
    clip: true

    Behavior on width {
        NumberAnimation {
            duration: root.collapsing ? OverlayConfig.collapseDuration : OverlayConfig.expandDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 0.75, 0.25, 1.0, 1.0, 1.0]
        }
    }
    Behavior on height {
        NumberAnimation {
            duration: root.collapsing ? OverlayConfig.collapseDuration : OverlayConfig.expandDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.2, 0.75, 0.25, 1.0, 1.0, 1.0]
        }
    }
}

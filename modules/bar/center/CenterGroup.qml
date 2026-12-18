import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services
import qs.modules.overlay

// The waveform, network state, and clock share one continuous pill surface.
Pill {
    id: root

    paddingLeft: CenterConfig.horizontalPadding
    paddingRight: CenterConfig.horizontalPadding
    spacing: CenterConfig.sectionSpacing
    opacity: (OverlayManager.mode === "closed" || OverlayManager.rightModuleMode)
        && !AudioService.osdVisible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    MediaSection { id: mediaSection; Layout.alignment: Qt.AlignVCenter }
    NetworkSection { id: networkSection; Layout.alignment: Qt.AlignVCenter }
    ClockSection { id: clockSection; Layout.alignment: Qt.AlignVCenter }

    overlayContent: Item {
        id: interactionLayer
        anchors.fill: parent

        readonly property real mediaEdge: Math.max(0, Math.min(root.width,
            root.paddingLeft + networkSection.x - root.spacing / 2))
        readonly property real connectivityEdge: Math.max(mediaEdge, Math.min(root.width,
            root.paddingLeft + clockSection.x - root.spacing / 2))

        MouseArea {
            x: 0; y: 0
            width: interactionLayer.mediaEdge
            height: parent.height
            enabled: !AudioService.osdVisible
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: OverlayManager.open("media")
        }
        MouseArea {
            x: interactionLayer.mediaEdge; y: 0
            width: interactionLayer.connectivityEdge - interactionLayer.mediaEdge
            height: parent.height
            enabled: !AudioService.osdVisible
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: OverlayManager.open("connectivity")
        }
        MouseArea {
            x: interactionLayer.connectivityEdge; y: 0
            width: root.width - interactionLayer.connectivityEdge
            height: parent.height
            enabled: !AudioService.osdVisible
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: OverlayManager.open("calendar")
        }

    }
}

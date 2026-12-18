import QtQuick
import Quickshell
import qs.config
import qs.modules.bar.left
import qs.modules.bar.center
import qs.modules.bar.right

PanelWindow {
    id: bar
    property alias centerPillWidth: centerGroup.width
    property alias powerPillWidth: rightGroup.powerPillWidth
    property alias profileAnchorRightOffset: rightGroup.profileAnchorRightOffset
    property alias profileAnchorWidth: rightGroup.profileAnchorWidth
    readonly property real rightMaxWidth: Math.max(0,
        width / 2 - centerGroup.width / 2 - RightBarConfig.centerGap)

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: BarConfig.topMargin
        left: BarConfig.sideMargin
        right: BarConfig.sideMargin
        bottom: 0
    }

    implicitHeight: BarConfig.height
    color: "transparent"

    LeftGroup {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
    }

    CenterGroup {
        id: centerGroup
        anchors.centerIn: parent
    }

    RightGroup {
        id: rightGroup
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        maxWidth: bar.rightMaxWidth
    }
}

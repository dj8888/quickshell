import QtQuick
import Quickshell
import qs.config
import qs.modules.bar.left
import qs.modules.bar.center

PanelWindow {
    id: bar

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
        anchors.centerIn: parent
    }
}

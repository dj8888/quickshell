import QtQuick
import qs.config

Item {
    id: root

    property string icon: "↶"
    property string amount: "10s"
    property int iconSize: 25
    property bool enabled: true
    signal clicked()

    implicitWidth: 48
    implicitHeight: 46
    opacity: enabled ? 1 : 0.42

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: hitArea.containsMouse ? Theme.neutralHover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fastDuration } }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 1
        text: root.icon
        color: Theme.text
        font.family: Theme.uiFontFamily
        font.pixelSize: root.iconSize
        font.weight: Font.Medium
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 1
        text: root.amount
        color: Theme.textSecondary
        font.family: Theme.uiFontFamily
        font.pixelSize: Theme.overlayMutedSize
    }

    MouseArea {
        id: hitArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}

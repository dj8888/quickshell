import QtQuick
import qs.config

Item {
    id: root

    property string icon: "↶"
    property string amount: "10s"
    property int iconSize: 25
    property bool enabled: true
    property bool keyboardFocusable: true
    signal clicked()

    implicitWidth: 48
    implicitHeight: 46
    opacity: enabled ? 1 : 0.42
    activeFocusOnTab: root.keyboardFocusable && root.enabled
    Keys.onReturnPressed: function(event) { root.clicked(); event.accepted = true; }
    Keys.onEnterPressed: function(event) { root.clicked(); event.accepted = true; }
    Keys.onSpacePressed: function(event) { root.clicked(); event.accepted = true; }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: hitArea.containsMouse || root.activeFocus ? Theme.neutralHover : "transparent"
        border.width: root.activeFocus ? 1 : 0
        border.color: Theme.neutralBorder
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

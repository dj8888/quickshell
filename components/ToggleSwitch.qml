import QtQuick
import qs.config

Item {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 44
    implicitHeight: 26
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: enabled
    Keys.onReturnPressed: function(event) { root.toggled(!root.checked); event.accepted = true; }
    Keys.onEnterPressed: function(event) { root.toggled(!root.checked); event.accepted = true; }
    Keys.onSpacePressed: function(event) { root.toggled(!root.checked); event.accepted = true; }

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.textBright : Theme.overlayElevated
        border.color: root.activeFocus ? Theme.textSecondary : Theme.overlayBorder
        border.width: root.activeFocus ? 1 : 0
        Behavior on color {
            ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
        }
    }

    Rectangle {
        id: thumb
        width: 18
        height: 18
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 4 : 4
        color: root.checked ? Theme.black : Theme.textBright
        Behavior on x {
            NumberAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}

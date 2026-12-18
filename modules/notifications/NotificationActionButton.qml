import QtQuick
import qs.config

Item {
    id: root
    property string label: ""
    property string accessibleName: label
    property bool selected: false
    property bool enabled: true
    signal activated()

    implicitWidth: labelText.implicitWidth + 18
    implicitHeight: 34

    Rectangle {
        anchors.fill: parent
        radius: 9
        color: mouse.containsMouse && root.enabled ? Theme.neutralHover : "transparent"
        border.width: root.selected ? 1 : 0
        border.color: Theme.neutralBorder
    }
    Text {
        id: labelText
        anchors.centerIn: parent
        text: root.label
        color: root.enabled ? (root.selected ? Theme.textBright : Theme.text) : Theme.textSecondary
        font.family: Theme.uiFontFamily
        font.pixelSize: 13
        font.weight: root.selected ? Font.Medium : Font.Normal
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.activated()
    }
    Accessible.name: root.accessibleName
    Accessible.role: Accessible.Button
}

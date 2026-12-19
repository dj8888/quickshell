import QtQuick
import QtQuick.Layouts
import qs.config

// Fixed-geometry icon button used by the Notification Center header and the
// notification group header. Hover never changes width, height, position or
// margins, so the hitbox stays completely stable while the pointer moves.
Rectangle {
    id: root

    property string icon: ""
    property color iconColor: Theme.text
    property string tooltip: ""
    property int buttonSize: 38
    property int iconPixelSize: 17
    property int cornerRadius: 10
    property bool hovered: false
    signal activated()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    Layout.preferredWidth: buttonSize
    Layout.preferredHeight: buttonSize

    radius: cornerRadius
    color: root.hovered && root.enabled ? Theme.neutralHover : "transparent"
    border.width: 1
    border.color: !root.enabled
        ? Qt.rgba(1, 1, 1, 0.06)
        : (root.hovered ? Theme.overlayBorder : Theme.neutralBorder)
    opacity: root.enabled ? 1 : 0.38

    Accessible.name: root.tooltip
    Accessible.role: Accessible.Button

    Behavior on color {
        ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
    }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.iconColor
        font.family: Theme.iconFontFamily
        font.pixelSize: root.iconPixelSize
    }

    MouseArea {
        id: hitMouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: root.activated()
    }
}

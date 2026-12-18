import QtQuick
import qs.config

Rectangle {
    id: root
    property string label: ""
    property bool selected: false
    property int labelSize: Theme.overlayTextSize
    property string fontFamily: Theme.fontFamily
    property int controlWidth: 0
    property int controlHeight: 0
    property bool keyboardFocusable: true
    property color selectedBackground: Theme.overlaySelected
    property color hoverBackground: Theme.hoverBackground
    property color outlineColor: Theme.overlayBorder
    signal clicked()

    implicitWidth: controlWidth > 0 ? controlWidth : labelText.implicitWidth + 22
    implicitHeight: controlHeight > 0 ? controlHeight : 34
    radius: 11
    activeFocusOnTab: root.keyboardFocusable && root.enabled
    color: selected ? root.selectedBackground
        : (mouse.containsMouse || activeFocus ? root.hoverBackground : "transparent")
    opacity: enabled ? 1 : 0.45
    border.width: selected || activeFocus ? 1 : 0
    border.color: activeFocus ? Theme.textSecondary : root.outlineColor

    Keys.onReturnPressed: function(event) { root.clicked(); event.accepted = true; }
    Keys.onEnterPressed: function(event) { root.clicked(); event.accepted = true; }
    Keys.onSpacePressed: function(event) { root.clicked(); event.accepted = true; }

    Text {
        id: labelText
        anchors.centerIn: parent
        text: root.label
        color: root.selected ? Theme.textBright : Theme.text
        font.family: root.fontFamily
        font.pixelSize: root.labelSize
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; enabled: root.enabled; onClicked: root.clicked() }
}

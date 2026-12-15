import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

Rectangle {
    implicitWidth: row.implicitWidth + 22
    implicitHeight: 30
    radius: height / 2
    color: "#000000"


    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Repeater {
            model: Hyprland.workspaces

            Rectangle{
                implicitWidth: modelData.active ? 11 : 6
                implicitHeight: implicitWidth
                radius: height / 2
                color: modelData.active ? "transparent" : "#88C0D0"
                border.width: modelData.active ? 2 : 0
                border.color: "#88C0D0"

                Behavior on implicitWidth {
                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}

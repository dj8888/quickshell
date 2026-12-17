import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.utils

// Existing center clock, preserved for now while only the left group is built.
Item {
    id: root

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    Poller {
        id: clock
        command: "date +%H:%M"
        interval: 60000
    }

    Pill {
        id: pill
        anchors.fill: parent
        paddingLeft: 11
        paddingRight: 11
        spacing: 7

        Text {
            text: "󰥔"
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: clock.value
            color: Theme.textBright
            font.family: Theme.fontFamily
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }
    }
}

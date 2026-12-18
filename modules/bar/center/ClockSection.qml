import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

RowLayout {
    id: root
    opacity: AudioService.osdVisible ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    spacing: CenterConfig.clockTextSpacing
    Layout.alignment: Qt.AlignVCenter

    Text {
        text: ClockService.timeText()
        color: Theme.textBright
        font.family: Theme.fontFamily
        font.pixelSize: CenterConfig.clockTimeSize
        font.weight: Font.DemiBold
        Layout.alignment: Qt.AlignVCenter
    }

    Text {
        text: ClockService.dateText()
        color: Theme.neutralTextSecondary
        font.family: Theme.fontFamily
        font.pixelSize: CenterConfig.clockDateSize
        Layout.alignment: Qt.AlignVCenter
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}

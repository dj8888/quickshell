import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

RowLayout {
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
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: CenterConfig.clockDateSize
        Layout.alignment: Qt.AlignVCenter
    }
}

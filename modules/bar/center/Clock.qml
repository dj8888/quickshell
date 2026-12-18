import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Reactive center clock using Quickshell's native SystemClock.
// Replaces the old Poller-based implementation.
// Format: HH:mm  AbbreviatedWeekday  Date
// e.g.: 14:32  Fri 18 Dec
Item {
    id: root

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    // ClockService provides a reactive SystemClock, eliminating the need for
    // minute-based polling. It aligns to actual clock boundaries for precision.
    readonly property var clockService: qs.services.ClockService

    readonly property string timeText: clockService ? clockService.timeText() : ""
    readonly property string dateText: clockService ? clockService.dateText() : ""

    Pill {
        id: pill
        anchors.fill: parent
        paddingLeft: 11
        paddingRight: 11
        spacing: 7

        // Media waveform indicator — managed by MediaSection; kept here for
        // structural completeness. Hidden when no player is playing.
        Text {
            text: "󰥔"
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
            visible: false
        }

        Text {
            text: timeText
            color: Theme.textBright
            font.family: Theme.fontFamily
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: dateText
            color: Theme.neutralTextSecondary
            font.family: Theme.fontFamily
            font.pixelSize: 10
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
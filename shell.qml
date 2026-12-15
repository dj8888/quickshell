import Quickshell
import QtQuick
import QtQuick.Layouts

import Quickshell.Services.Mpris

PanelWindow {
    id: bar

    anchors { top: true; left: true; right: true; }
    margins { top: 4; left: 4; right: 4; }
    implicitHeight: 30
    // color: "red"
    color: "transparent"

    // Pill {
    //     anchors.centerIn: parent
    //     icon: "󰥔"
    //     label: "10:10"
    // }

    Poller {
        id: clock
        command: "date +%H:%M"
        interval: 60000
    }

    RowLayout {
        id: centerGroup
        anchors.centerIn: parent
        spacing: 8

        Pill { icon: "󰥔"; label: clock.value }
    }

    RowLayout {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Workspaces {}
    }

    readonly property var player: Mpris.players.values.find(
        p => p.isPlaying
    ) ?? Mpris.players.values[0] ?? null

}



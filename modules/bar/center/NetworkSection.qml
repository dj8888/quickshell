import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root

    visible: !NetworkService.hidden && NetworkService.kind !== "hidden"
    opacity: AudioService.osdVisible ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    implicitWidth: visible ? iconLabel.implicitWidth : 0
    implicitHeight: BarConfig.height

    Text {
        id: iconLabel
        anchors.centerIn: parent
        text: NetworkService.kind === "wifi" ? wifiSignalIcon() : NetworkService.icon
        color: NetworkService.iconColor
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    // Nerd Font provides four Wi-Fi strength glyphs (one through four arcs).
    // Keep the network reading unchanged and map its percentage to four clear
    // visual steps; a mid-range 48% connection therefore shows two arcs.
    function wifiSignalIcon() {
        if (NetworkService.signalStrength >= 75) return "󰤨";
        if (NetworkService.signalStrength >= 50) return "󰤥";
        if (NetworkService.signalStrength >= 25) return "󰤢";
        return "󰤟";
    }
}

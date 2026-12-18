import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root
    visible: true
    opacity: visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: visible ? 110 : 100; easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.centerIn: parent
        spacing: 14
        Text {
            text: iconForState()
            color: Theme.textBright
            font.family: Theme.iconFontFamily
            font.pixelSize: OverlayConfig.osdIconSize
            Layout.alignment: Qt.AlignVCenter
        }
        Rectangle {
            width: OverlayConfig.osdBarWidth
            height: 6
            radius: 2
            color: Theme.overlayElevated
            clip: true
            Rectangle {
                visible: AudioService.osdKind === "volume"
                width: parent.width * (2 / 3) * Math.min(1, AudioService.osdLevel)
                height: parent.height
                radius: parent.radius
                color: Theme.text
                Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                x: AudioService.osdKind === "volume" ? parent.width * (2 / 3) : 0
                width: AudioService.osdKind === "volume"
                    ? parent.width / 3 * Math.max(0, Math.min(1, (AudioService.osdLevel - 1) / 0.5))
                    : parent.width * AudioService.osdLevel
                height: parent.height
                radius: parent.radius
                color: AudioService.osdKind === "volume" && AudioService.osdLevel > 1 ? Theme.orange : Theme.text
                Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            }
            Layout.alignment: Qt.AlignVCenter
        }
        Text {
            text: Math.round(AudioService.osdLevel * 100) + "%"
            visible: AudioService.osdKind !== "keyboard"
            color: Theme.neutralTextSecondary
            font.family: Theme.fontFamily
            font.pixelSize: OverlayConfig.osdPercentSize
            Layout.alignment: Qt.AlignVCenter
        }
    }

    TapHandler { onTapped: AudioService.dismiss() }
    function iconForState() {
        if (AudioService.osdKind === "brightness") {
            if (AudioService.osdLevel < 0.34) return "󰃞";
            if (AudioService.osdLevel < 0.67) return "󰃟";
            return "󰃠";
        }
        if (AudioService.osdKind === "keyboard") return "󰌌";
        if (AudioService.osdKind === "microphone") return AudioService.osdMuted ? "󰍭" : "󰍬";
        if (AudioService.osdMuted || AudioService.osdLevel <= 0.001) return "󰝟";
        if (AudioService.osdLevel < 0.34) return "󰕿";
        if (AudioService.osdLevel < 0.67) return "󰖀";
        return "󰕾";
    }
}

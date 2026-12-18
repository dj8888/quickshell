import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.config

Item {
    id: root
    property string heading: ""
    property int count: devices.length
    property string kind: "wifi"
    property var devices: []
    property string emptyTitle: kind === "wifi" ? "No saved networks" : "No paired devices"
    property string emptySubtitle: kind === "wifi" ? "Nearby networks will appear here →" : "Nearby devices will appear here →"
    signal activated(var item)

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: root.heading
                color: Theme.neutralTextSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 0.7
            }
            Rectangle {
                implicitWidth: countLabel.implicitWidth + 12
                implicitHeight: 20
                radius: 10
                color: Theme.connectivitySurface
                Text {
                    id: countLabel
                    anchors.centerIn: parent
                    text: root.count
                    color: Theme.neutralTextSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 11
                }
            }
            Item { Layout.fillWidth: true }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            model: root.devices
            delegate: Rectangle {
                required property var modelData
                width: list.width
                height: 64
                radius: 12
                color: "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 10
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 7
                        Layout.preferredHeight: 7
                        radius: 4
                        color: modelData.connected ? Theme.green : Theme.neutralTextSecondary
                        opacity: modelData.connected || modelData.paired || modelData.bonded ? 1 : 0.48
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            Layout.fillWidth: true
                            text: root.kind === "wifi" ? modelData.name : (modelData.name || modelData.deviceName || "Unknown device")
                            color: Theme.text
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.kind === "wifi"
                                ? (modelData.connected ? "Connected" : modelData.known ? "Saved network" : "Available")
                                : (modelData.connected ? "Connected" : modelData.paired || modelData.bonded ? "Paired" : modelData.pairing ? "Pairing…" : "Nearby")
                            color: modelData.connected ? Theme.green : Theme.neutralTextSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: Theme.overlayMutedSize
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        spacing: 5
                        Rectangle {
                            visible: root.kind === "wifi"
                            implicitWidth: signalContent.implicitWidth + 12
                            implicitHeight: 30
                            radius: 10
                            color: Theme.connectivitySurface
                            border.width: 1
                            border.color: Theme.connectivityBorder
                            RowLayout {
                                id: signalContent
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    text: root.signalGlyph(modelData.signalStrength)
                                    color: Theme.neutralTextSecondary
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 15
                                }
                                Text {
                                    text: Math.round((modelData.signalStrength || 0) * 100) + "%"
                                    color: Theme.neutralTextSecondary
                                    font.family: Theme.uiFontFamily
                                    font.pixelSize: 13
                                }
                            }
                        }
                        Rectangle {
                            visible: root.kind === "wifi"
                            implicitWidth: securityLabel.implicitWidth + 12
                            implicitHeight: 30
                            radius: 10
                            color: Theme.connectivitySurface
                            border.width: 1
                            border.color: Theme.connectivityBorder
                            Text {
                                id: securityLabel
                                anchors.centerIn: parent
                                text: root.securityText(modelData.security)
                                color: Theme.neutralTextSecondary
                                font.family: Theme.uiFontFamily
                                font.pixelSize: Theme.overlayMutedSize + 1
                            }
                        }
                        Text {
                            text: "›"
                            color: rowMouse.containsMouse ? Theme.textBright : Theme.neutralTextSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 18
                        }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.activated(modelData)
                }
                Rectangle {
                    enabled: false
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    height: Theme.underlineHeight
                    radius: height / 2
                    color: modelData.connected ? Theme.underline : Theme.textSecondary
                    opacity: modelData.connected ? 1 : rowMouse.containsMouse ? 0.55 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic } }
                }
            }

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 14
                visible: root.devices.length === 0
                spacing: 5
                Text {
                    text: root.emptyTitle
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayTextSize
                }
                Text {
                    text: root.emptySubtitle
                    color: Theme.neutralTextSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayMutedSize
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    function signalGlyph(strength) {
        const percent = Number(strength || 0) * 100;
        if (percent >= 80) return "󰤨";
        if (percent >= 60) return "󰤥";
        if (percent >= 40) return "󰤢";
        if (percent >= 20) return "󰤟";
        return "󰤯";
    }
    function securityText(security) {
        const value = WifiSecurityType.toString(security).toLowerCase();
        if (value === "open") return "Open";
        if (value === "owe") return "OWE";
        if (value.indexOf("sae") >= 0 || value.indexOf("wpa3") >= 0) return "WPA3";
        if (value.indexOf("wpa2") >= 0) return "WPA2";
        if (value.indexOf("wpa") >= 0) return "WPA";
        return "Secure";
    }
}

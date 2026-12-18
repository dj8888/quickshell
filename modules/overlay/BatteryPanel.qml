import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Battery and charge-threshold information only; session actions are separate.
Item {
    id: root

    property real padding: 18
    readonly property real contentWidth: Math.max(0, width - padding * 2)

    Component.onCompleted: Qt.callLater(function() {
        if (PowerService.thresholdSupported && !PowerService.thresholdToggling)
            toggleButton.forceActiveFocus();
        else
            root.forceActiveFocus();
    })

    ColumnLayout {
        id: column
        x: root.padding
        y: root.padding
        width: root.contentWidth
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 13
            Text {
                text: PowerService.hasBattery ? PowerService.batteryIcon : "󰐥"
                color: PowerService.hasBattery ? PowerService.batteryColor : Theme.text
                font.family: Theme.iconFontFamily
                font.pixelSize: 30
                Layout.alignment: Qt.AlignVCenter
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                RowLayout {
                    spacing: 9
                    Text {
                        text: PowerService.hasBattery ? PowerService.roundedPercentage + "%" : "No battery"
                        color: PowerService.hasBattery ? PowerService.batteryColor : Theme.text
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 21
                        font.weight: Font.DemiBold
                    }
                    Text {
                        visible: PowerService.hasBattery
                        text: PowerService.batteryStateText
                        color: Theme.text
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 13
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: PowerService.hasBattery
                        ? PowerService.batteryModel + " · "
                            + (PowerService.plugged ? "Connected to AC" : "On battery")
                        : "UPower reports no present battery"
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
        }

        Rectangle {
            visible: PowerService.pendingCharge
            Layout.fillWidth: true
            radius: 11
            color: Theme.overlayElevated
            border.width: 1
            border.color: Theme.overlayBorder
            implicitHeight: pendingText.implicitHeight + 20
            Text {
                id: pendingText
                x: 11
                y: 10
                width: parent.width - 22
                text: "Pending charge · AC is connected; the battery is waiting at its charge limit."
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            }
        }

        Rectangle {
            visible: PowerService.thresholdSupported
            Layout.fillWidth: true
            radius: 12
            color: Theme.overlayElevated
            border.width: 1
            border.color: Theme.overlayBorder
            implicitHeight: thresholdColumn.implicitHeight + 22
            ColumnLayout {
                id: thresholdColumn
                x: 12
                y: 11
                width: parent.width - 24
                spacing: 11
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    ColumnLayout {
                        spacing: 3
                        Text {
                            text: "Charge threshold"
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: PowerService.thresholdEnabled ? "Enabled" : "Disabled"
                            color: PowerService.thresholdEnabled ? Theme.green : Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        id: toggleButton
                        activeFocusOnTab: !PowerService.thresholdToggling
                        Layout.preferredWidth: toggleText.implicitWidth + 26
                        Layout.preferredHeight: 34
                        radius: 9
                        color: toggleMouse.containsMouse ? Theme.overlaySelected : "transparent"
                        border.width: 1
                        border.color: activeFocus ? Theme.textSecondary : Theme.overlayBorder
                        Keys.onReturnPressed: function(event) {
                            PowerService.setThresholdEnabled(!PowerService.thresholdEnabled);
                            event.accepted = true;
                        }
                        Keys.onEnterPressed: function(event) {
                            PowerService.setThresholdEnabled(!PowerService.thresholdEnabled);
                            event.accepted = true;
                        }
                        Keys.onSpacePressed: function(event) {
                            PowerService.setThresholdEnabled(!PowerService.thresholdEnabled);
                            event.accepted = true;
                        }
                        opacity: PowerService.thresholdToggling ? 0.55 : 1
                        Text {
                            id: toggleText
                            anchors.centerIn: parent
                            text: PowerService.thresholdEnabled ? "Disable" : "Enable"
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                        MouseArea {
                            id: toggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !PowerService.thresholdToggling
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerService.setThresholdEnabled(!PowerService.thresholdEnabled)
                        }
                    }
                }

                RowLayout {
                    spacing: 8
                    Rectangle {
                        radius: 8
                        color: Theme.overlaySurface
                        border.width: 1
                        border.color: Theme.overlayBorder
                        implicitWidth: startLabel.implicitWidth + 20
                        implicitHeight: 30
                        Text {
                            id: startLabel
                            anchors.centerIn: parent
                            text: "Start  " + PowerService.thresholdStart + "%"
                            color: Theme.text
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                        }
                    }
                    Rectangle {
                        radius: 8
                        color: Theme.overlaySurface
                        border.width: 1
                        border.color: Theme.overlayBorder
                        implicitWidth: endLabel.implicitWidth + 20
                        implicitHeight: 30
                        Text {
                            id: endLabel
                            anchors.centerIn: parent
                            text: "Stop  " + PowerService.thresholdEnd + "%"
                            color: Theme.text
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: "Threshold values are set by firmware and are read-only here."
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 12
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }
                Text {
                    visible: PowerService.thresholdToggleError.length > 0
                        || PowerService.thresholdError.length > 0
                    Layout.fillWidth: true
                    text: PowerService.thresholdToggleError.length > 0
                        ? PowerService.thresholdToggleError : PowerService.thresholdError
                    color: Theme.red
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 12
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }
            }
        }

        Text {
            visible: !PowerService.thresholdSupported && PowerService.hasBattery
            Layout.fillWidth: true
            text: "Charge thresholds are not supported by this battery."
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 12
        }
    }
}

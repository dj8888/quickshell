import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// One continuous Power pill with separate battery and session-action targets.
Pill {
    id: root

    readonly property bool sessionOpen: OverlayManager.mode === "power"
    readonly property bool batteryOpen: OverlayManager.mode === "battery"
    readonly property bool panelOpen: sessionOpen || batteryOpen
    readonly property bool panelClosing: panelOpen && OverlayManager.closing

    opacity: sessionOpen ? 0 : 1
    paddingLeft: RightBarConfig.powerPaddingLeft
    paddingRight: RightBarConfig.powerPaddingRight
    spacing: RightBarConfig.powerTextSpacing

    Item {
        id: batteryTarget
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: batteryContent.implicitWidth + 4
        Layout.preferredHeight: BarConfig.height

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            radius: 8
            color: batteryHover.containsMouse || root.batteryOpen
                ? Theme.hoverBackground : "transparent"
            Behavior on color {
                ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
            }
        }
        RowLayout {
            id: batteryContent
            anchors.centerIn: parent
            spacing: 4
            Text {
                text: PowerService.hasBattery ? PowerService.batteryIcon : ""
                color: PowerService.hasBattery ? PowerService.batteryColor : "transparent"
                font.family: Theme.iconFontFamily
                font.pixelSize: RightBarConfig.powerIconSize
            }
            Text {
                visible: PowerService.hasBattery
                text: PowerService.roundedPercentage + "%"
                color: PowerService.batteryColor
                font.family: Theme.uiFontFamily
                font.pixelSize: RightBarConfig.compactTextSize
                font.weight: Font.DemiBold
            }
        }
        MouseArea {
            id: batteryHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.batteryOpen) OverlayManager.close();
                else OverlayManager.open("battery");
            }
        }
    }

    Item {
        id: powerTarget
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: powerIcon.implicitWidth + 4
        Layout.preferredHeight: BarConfig.height

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 3
            anchors.bottomMargin: 3
            radius: 8
            color: powerHover.containsMouse || root.sessionOpen
                ? Theme.hoverBackground : "transparent"
            Behavior on color {
                ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
            }
        }
        Text {
            id: powerIcon
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -1
            text: "⏻"
            color: Theme.text
            font.family: Theme.iconFontFamily
            font.pixelSize: RightBarConfig.powerActionIconSize
        }
        MouseArea {
            id: powerHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (root.sessionOpen) OverlayManager.close();
                else OverlayManager.open("power");
            }
        }
    }

    PopupWindow {
        id: batteryTooltip
        visible: batteryHover.containsMouse && OverlayManager.mode === "closed"
        color: "transparent"
        implicitWidth: tooltipCard.implicitWidth
        implicitHeight: tooltipCard.implicitHeight
        anchor.item: batteryTarget
        anchor.rect.x: batteryTarget.width / 2 - implicitWidth / 2
        anchor.rect.y: batteryTarget.height + BarConfig.hoverCardGap
        anchor.adjustment: PopupAdjustment.Slide
        HoverCard {
            id: tooltipCard
            anchors.fill: parent
            padding: 10
            Text {
                text: PowerService.batterySummary()
                textFormat: Text.PlainText
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                Layout.maximumWidth: 300
                Layout.preferredWidth: Math.min(implicitWidth, 300)
            }
            Text {
                text: PowerService.batteryDetails()
                textFormat: Text.PlainText
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                lineHeight: 1.15
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                Layout.maximumWidth: 300
                Layout.preferredWidth: Math.min(implicitWidth, 300)
            }
        }
    }

    PopupWindow {
        id: powerTooltip
        visible: powerHover.containsMouse && OverlayManager.mode === "closed"
        color: "transparent"
        implicitWidth: powerTooltipCard.implicitWidth
        implicitHeight: powerTooltipCard.implicitHeight
        anchor.item: powerTarget
        anchor.rect.x: powerTarget.width / 2 - implicitWidth / 2
        anchor.rect.y: powerTarget.height + BarConfig.hoverCardGap
        anchor.adjustment: PopupAdjustment.Slide
        HoverCard {
            id: powerTooltipCard
            anchors.fill: parent
            padding: 10
            Text {
                text: "Power options"
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }
}

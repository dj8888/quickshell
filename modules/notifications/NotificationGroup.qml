import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services

// One application group. The group owns the shared card surface, shadow, app
// identity, timestamp, count, expand/collapse and dismissal controls. Cards
// inside the group only render notification-specific content, so a group of
// several notifications never stacks duplicate backgrounds or headers.
Item {
    id: root

    property var group: null
    property bool popupStyle: false
    property bool expansionEnabled: true
    property bool expanded: false

    readonly property var latestNotification: group && group.latest ? group.latest : null
    readonly property int count: group ? Number(group.count || 0) : 0
    readonly property int tone: group ? Number(group.tone || 0) : 0
    readonly property var otherItems: {
        if (!group || !group.items)
            return [];
        const result = [];
        for (const item of group.items) {
            if (item.notification !== latestNotification)
                result.push(item);
        }
        return result;
    }

    readonly property color toneColor: tone === 3 ? Theme.red
        : tone === 2 ? Theme.yellow
        : tone === 1 ? Theme.accentSecondary
        : Theme.textSecondary
    readonly property color surfaceBorder: tone === 3
        ? Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.34)
        : tone === 2
            ? Qt.rgba(Theme.yellow.r, Theme.yellow.g, Theme.yellow.b, 0.28)
            : tone === 1
                ? Qt.rgba(Theme.accentSecondary.r, Theme.accentSecondary.g, Theme.accentSecondary.b, 0.24)
                : Theme.cardBorder
    readonly property int horizontalPadding: popupStyle ? 14 : 16
    readonly property int verticalPadding: popupStyle ? 12 : 14
    readonly property int iconSize: popupStyle ? 34 : 34
    readonly property int headerActionSize: popupStyle ? 26 : 28

    implicitWidth: 320
    implicitHeight: content.implicitHeight + verticalPadding * 2

    // The card surface and its shadow stay exactly within the item's own
    // geometry. RectangularShadow paints only the shadow around the card;
    // the mask therefore hugs the real card rectangle and excludes the shadow.
    RectangularShadow {
        id: cardShadow
        anchors.fill: parent
        radius: Theme.cardRadius
        blur: root.popupStyle ? 18 : 22
        spread: 2
        offset: Qt.vector2d(0, root.popupStyle ? 4 : 5)
        color: Qt.rgba(0, 0, 0, root.popupStyle ? 0.42 : 0.38)
        antialiasing: true
    }

    Rectangle {
        id: cardSurface
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.cardBackground
        border.width: 1
        border.color: root.surfaceBorder

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: root.toneColor
            opacity: root.tone === 0 ? 0.018 : 0.045
        }

        Rectangle {
            x: 1
            y: 14
            width: 3
            height: Math.max(22, parent.height - 28)
            radius: 1.5
            color: root.toneColor
            opacity: root.tone === 0 ? 0.20 : (root.tone === 3 ? 0.92 : 0.62)
        }
    }

    ColumnLayout {
        id: content
        x: root.horizontalPadding
        y: root.verticalPadding
        width: root.width - root.horizontalPadding * 2
        spacing: root.popupStyle ? 8 : 10

        RowLayout {
            Layout.fillWidth: true
            spacing: root.popupStyle ? 8 : 10

            NotificationIcon {
                notification: root.latestNotification
                iconSize: root.iconSize
                Layout.preferredWidth: root.iconSize
                Layout.preferredHeight: root.iconSize
                Layout.alignment: Qt.AlignTop
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.group ? String(root.group.appName || "Notification") : "Notification"
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: root.popupStyle ? 13 : 14
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }

                Text {
                    visible: root.count > 1
                    text: root.count + " new"
                    color: root.toneColor
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 10
                    opacity: root.tone === 0 ? 0.7 : 0.9
                }
            }

            Rectangle {
                visible: root.count > 1
                implicitWidth: Math.max(20, groupCount.implicitWidth + 10)
                implicitHeight: 18
                radius: 9
                color: Theme.overlayElevated
                border.width: 1
                border.color: Theme.neutralBorder

                Text {
                    id: groupCount
                    anchors.centerIn: parent
                    text: String(root.count)
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }

            Text {
                text: root.latestNotification
                    ? Qt.formatTime(new Date(NotificationService.receivedAt[Number(root.latestNotification.id)] || Date.now()), "hh:mm")
                    : ""
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: 11
                Layout.alignment: Qt.AlignVCenter
            }

            NotificationCenterAction {
                visible: root.expansionEnabled && root.count > 1
                buttonSize: root.headerActionSize
                iconPixelSize: 12
                cornerRadius: 7
                icon: root.expanded ? "\u{F0143}" : "\u{F0140}"
                iconColor: Theme.textSecondary
                tooltip: root.expanded ? "Collapse" : "Expand"
                onActivated: root.expanded = !root.expanded
            }

            NotificationCenterAction {
                buttonSize: root.headerActionSize
                iconPixelSize: 12
                cornerRadius: 7
                icon: "\u{F0156}"
                iconColor: Theme.textSecondary
                tooltip: "Dismiss"
                onActivated: if (root.group) NotificationService.dismissGroup(root.group)
            }
        }

        NotificationCard {
            Layout.fillWidth: true
            notification: root.latestNotification
            popupStyle: root.popupStyle
            maxImageHeight: root.popupStyle
                ? NotificationConfig.popupMaxImageHeight
                : NotificationConfig.centerMaxImageHeight
        }

        Repeater {
            model: root.expanded ? root.otherItems : []

            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.cardBorder
                }

                NotificationCard {
                    Layout.fillWidth: true
                    notification: modelData.notification
                    popupStyle: root.popupStyle
                    showTime: true
                    showDismiss: true
                    maxImageHeight: root.popupStyle
                        ? NotificationConfig.popupMaxImageHeight
                        : NotificationConfig.centerMaxImageHeight
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.count > 1 && !root.expanded
            text: "+ " + (root.count - 1) + " more"
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 11
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = true
            }
        }
    }

    // Non-consuming hover handler: entering the group pauses every expiration
    // timer in the group, leaving resumes from the exact remaining time.
    HoverHandler {
        id: groupHover
        enabled: root.popupStyle
        blocking: false
        onHoveredChanged: {
            if (!root.group)
                return;
            if (hovered)
                NotificationService.pauseGroupHover(root.group.key);
            else
                NotificationService.resumeGroupHover(root.group.key);
        }
    }
}

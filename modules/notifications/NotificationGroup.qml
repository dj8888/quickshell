import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    property var group: null
    property bool expanded: false
    property bool popupStyle: false
    property bool expansionEnabled: true
    readonly property var otherItems: group
        ? group.items.filter(item => item.notification !== group.latest) : []

    implicitHeight: content.implicitHeight + 24

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.cardBackground
        border.width: 1
        border.color: root.group && root.group.urgency === 2
            ? Qt.alpha(Theme.red, 0.48) : Theme.cardBorder
    }
    Rectangle {
        x: 0
        y: 13
        width: 2
        height: Math.max(24, parent.height - 26)
        radius: 1
        color: root.group && root.group.urgency === 2 ? Theme.red : Theme.textSecondary
        opacity: root.group && root.group.urgency === 2 ? 0.95 : 0.28
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 13
        anchors.topMargin: 11
        anchors.bottomMargin: 11
        spacing: 8

        RowLayout {
            id: header
            Layout.fillWidth: true
            spacing: 8
            Image {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                source: root.group && root.group.latest ? iconSource(root.group.latest.appIcon) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: source.toString().length > 0
            }
            Text {
                Layout.fillWidth: true
                text: root.group ? root.group.appName : "Notification"
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
            Rectangle {
                visible: root.group && root.group.count > 1
                implicitWidth: groupCount.implicitWidth + 12
                implicitHeight: 21
                radius: 10
                color: Theme.overlayElevated
                Text {
                    id: groupCount
                    anchors.centerIn: parent
                    text: root.group ? String(root.group.count) : ""
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }
            Text {
                text: root.group && root.group.latest
                    ? Qt.formatTime(new Date(NotificationService.receivedAt[Number(root.group.latest.id)] || Date.now()), "hh:mm") : ""
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: 11
            }
            Text {
                visible: root.expansionEnabled && root.group && root.group.count > 1
                text: root.expanded ? "⌃" : "⌄"
                color: Theme.textSecondary
                font.pixelSize: 16
                id: expandArrow
            }
            Text {
                id: dismissGroup
                text: "×"
                color: Theme.textSecondary
                font.pixelSize: 19
                MouseArea {
                    id: dismissMouse
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: dismissGroup.top
                    anchors.bottom: dismissGroup.bottom
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.group) NotificationService.dismissGroup(root.group)
                }
            }
            MouseArea {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: expandArrow.top
                anchors.bottom: expandArrow.bottom
                z: -1
                enabled: root.expansionEnabled && root.group && root.group.count > 1
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }
        }

        NotificationCard {
            Layout.fillWidth: true
            notification: root.group ? root.group.latest : null
            compact: root.popupStyle
        }

        Repeater {
            model: root.expanded ? root.otherItems : []
            delegate: ColumnLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.cardBorder
                }
                NotificationCard {
                    Layout.fillWidth: true
                    notification: modelData.notification
                    compact: root.popupStyle
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.popupStyle && root.group && root.group.count > 1 && !root.expanded
            text: root.group ? "+ " + (root.group.count - 1) + " more" : ""
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 12
        }
    }

    function iconSource(name) {
        const value = String(name || "");
        if (!value.length)
            return Quickshell.iconPath("dialog-information", true);
        if (value.startsWith("/") || value.startsWith("file:") || value.startsWith("image:"))
            return value;
        return Quickshell.iconPath(value, true) || Quickshell.iconPath("dialog-information", true);
    }
}

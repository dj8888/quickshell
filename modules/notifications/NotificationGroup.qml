import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root
    property var group: null
    property bool expanded: false
    property bool popupStyle: false
    property bool expansionEnabled: true

    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column
        width: parent.width
        spacing: 7

        Item {
            Layout.fillWidth: true
            implicitHeight: header.implicitHeight
            RowLayout {
                id: header
                anchors.fill: parent
                spacing: 8
                Text {
                    Layout.fillWidth: true
                    text: root.group ? root.group.appName : ""
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Text {
                    visible: root.group && root.group.count > 1
                    text: root.group ? String(root.group.count) : ""
                    color: Theme.textBright
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
                }
                Text {
                    visible: root.expansionEnabled && root.group && root.group.count > 1
                    text: root.expanded ? "⌃" : "⌄"
                    color: Theme.textSecondary
                    font.pixelSize: 16
                }
                Text {
                    id: dismissGroup
                    text: "×"
                    color: Theme.textSecondary
                    font.pixelSize: 18
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.group) NotificationService.dismissGroup(root.group)
                    }
                }
            }
            MouseArea {
                anchors.fill: parent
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
            model: root.expanded && root.group ? root.group.items.slice(1) : []
            delegate: NotificationCard {
                required property var modelData
                Layout.fillWidth: true
                notification: modelData.notification
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.popupStyle && root.group && root.group.count > 1 && !root.expanded
            text: root.group ? "+ " + (root.group.count - 1) + " more" : ""
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: Theme.fontSize
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -2
        enabled: root.expansionEnabled && root.group && root.group.count > 1
        onClicked: root.expanded = !root.expanded
    }
}

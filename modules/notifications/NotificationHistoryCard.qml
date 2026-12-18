import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    property var entry
    implicitHeight: card.implicitHeight

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: content.implicitHeight + 22
        radius: Theme.cardRadius
        color: Theme.cardBackground
        border.width: 1
        border.color: Theme.cardBorder

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: 11
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Image {
                    Layout.preferredWidth: 24; Layout.preferredHeight: 24
                    source: historyIcon(root.entry ? root.entry.appIcon : "")
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Text {
                    Layout.fillWidth: true
                    text: root.entry ? root.entry.appName : ""
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSize
                    elide: Text.ElideRight
                }
                Text {
                    text: root.entry ? Qt.formatTime(new Date(root.entry.timestamp), "hh:mm") : ""
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
                }
                Text {
                    text: "×"
                    color: Theme.textSecondary
                    font.pixelSize: 18
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationService.removeHistory(Number(root.entry.id))
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                text: root.entry ? root.entry.summary : ""
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.fontSize + 1
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }
            Text {
                Layout.fillWidth: true
                visible: root.entry && root.entry.body.length > 0
                text: root.entry ? root.entry.body : ""
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.fontSize
                wrapMode: Text.Wrap
                maximumLineCount: 5
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
        }
    }

    function historyIcon(name) {
        const value = String(name || "");
        if (!value.length)
            return Quickshell.iconPath("dialog-information", true);
        if (value.startsWith("/") || value.startsWith("file:"))
            return value;
        return Quickshell.iconPath(value, true) || Quickshell.iconPath("dialog-information", true);
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

// The containing NotificationGroup owns the single card surface. This child
// supplies only the notification's title, body, image and actionable rows.
Item {
    id: root
    required property var notification
    property bool compact: false

    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content
        width: parent.width
        spacing: 8

        MouseArea {
            Layout.fillWidth: true
            implicitHeight: textBlock.implicitHeight
            cursorShape: defaultAction() ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                const action = defaultAction();
                if (action)
                    action.invoke();
            }
            ColumnLayout {
                id: textBlock
                anchors.fill: parent
                spacing: 4
                Text {
                    id: title
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.notification ? String(root.notification.summary || "") : ""
                    color: Theme.textBright
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 2 : 4
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    id: body
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.notification ? String(root.notification.body || "") : ""
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 13
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 4 : 10
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }

        Image {
            Layout.fillWidth: true
            Layout.maximumHeight: root.compact ? 112 : 176
            visible: root.notification !== null && source.toString().length > 0
            source: root.notification ? String(root.notification.image || "") : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 7
            visible: actionRepeater.count > 0
            Repeater {
                id: actionRepeater
                model: root.notification ? (root.notification.actions || []).filter(action => action.identifier !== "default") : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: Math.min(actionText.implicitWidth + 22, parent.width)
                    implicitHeight: 32
                    radius: 9
                    color: actionMouse.containsMouse ? Theme.neutralHover : "transparent"
                    border.width: 1
                    border.color: Theme.neutralBorder
                    Text {
                        id: actionText
                        anchors.centerIn: parent
                        text: modelData.text
                        color: Theme.text
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.invoke()
                    }
                }
            }
        }

        RowLayout {
            visible: root.notification !== null && root.notification.hasInlineReply
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: 8
                color: Theme.black
                border.width: 1
                border.color: Theme.neutralBorder
                TextInput {
                    id: replyInput
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 13
                    clip: true
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !replyInput.text && !replyInput.activeFocus
                        text: root.notification ? (root.notification.inlineReplyPlaceholder || "Reply…") : "Reply…"
                        color: Theme.textSecondary
                        font: replyInput.font
                    }
                    Keys.onReturnPressed: submitReply()
                    Keys.onEnterPressed: submitReply()
                    function submitReply() {
                        if (!replyInput.text.length)
                            return;
                        root.notification.sendInlineReply(replyInput.text);
                        replyInput.text = "";
                    }
                }
            }
            Rectangle {
                width: 68
                height: 36
                radius: 8
                color: sendMouse.containsMouse ? Theme.neutralHover : "transparent"
                border.width: 1
                border.color: Theme.neutralBorder
                Text { anchors.centerIn: parent; text: "Send"; color: Theme.text; font.family: Theme.uiFontFamily; font.pixelSize: 13 }
                MouseArea { id: sendMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: replyInput.submitReply() }
            }
        }
    }

    function defaultAction() {
        if (!root.notification)
            return null;
        const actions = root.notification.actions || [];
        return actions.find(action => action.identifier === "default") || null;
    }
}

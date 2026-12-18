import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    required property var notification
    property bool compact: false
    property bool showClose: true
    property int urgency: notification ? Number(notification.urgency) : 1
    readonly property color stateColor: urgency === 2 ? Theme.red
        : urgency === 0 ? Theme.textSecondary : Theme.text

    implicitHeight: content.implicitHeight + 20

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Theme.cardBackground
        border.width: 1
        border.color: root.urgency === 2 ? Qt.alpha(Theme.red, 0.48) : Theme.cardBorder
    }
    Rectangle {
        x: 0; y: 12; width: 3; height: Math.max(22, parent.height - 24)
        radius: 2
        color: root.stateColor
        opacity: root.urgency === 1 ? 0.55 : 0.9
    }

    ColumnLayout {
        id: content
        x: 14; y: 10
        width: parent.width - 24
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            spacing: 9
            Image {
                Layout.preferredWidth: root.compact ? 38 : 34
                Layout.preferredHeight: root.compact ? 38 : 34
                source: root.notification ? iconSource(root.notification.appIcon) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                visible: source.toString().length > 0
            }
            Text {
                Layout.fillWidth: true
                text: root.notification ? (root.notification.appName || root.notification.desktopEntry || "Notification") : "Notification"
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.fontSize
                elide: Text.ElideRight
            }
            Text {
                text: timestampText()
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.fontSizeSmall + 1
            }
            Text {
                visible: root.showClose && root.notification !== null
                text: "×"
                color: Theme.textSecondary
                font.pixelSize: 20
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.notification.dismiss()
                }
            }
        }

        MouseArea {
            Layout.fillWidth: true
            implicitHeight: title.implicitHeight + body.implicitHeight + 3
            cursorShape: defaultAction() ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                const action = defaultAction();
                if (action)
                    action.invoke();
            }
            ColumnLayout {
                id: textBlock
                anchors.fill: parent
                spacing: 3
                Text {
                    id: title
                    Layout.fillWidth: true
                    text: root.notification ? (root.notification.summary || "") : ""
                    color: Theme.textBright
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayTextSize + 1
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 2 : 3
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                Text {
                    id: body
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.notification ? (root.notification.body || "") : ""
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayTextSize
                    wrapMode: Text.Wrap
                    maximumLineCount: root.compact ? 4 : 9
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
        }

        Image {
            Layout.fillWidth: true
            Layout.maximumHeight: 150
            visible: root.notification !== null && source.toString().length > 0
            source: root.notification ? (root.notification.image || "") : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: root.notification ? (root.notification.actions || []).filter(action => action.identifier !== "default") : []
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: actionText.implicitWidth + 20
                    implicitHeight: 30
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
                        font.pixelSize: Theme.fontSize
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
            Rectangle {
                Layout.fillWidth: true
                height: 34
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
                    font.pixelSize: Theme.fontSize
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
                width: 66; height: 34; radius: 8
                color: sendMouse.containsMouse ? Theme.neutralHover : "transparent"
                border.width: 1; border.color: Theme.neutralBorder
                Text { anchors.centerIn: parent; text: "Send"; color: Theme.text; font.family: Theme.uiFontFamily; font.pixelSize: Theme.fontSize }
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
    function iconSource(name) {
        const value = String(name || "");
        if (!value.length)
            return Quickshell.iconPath("dialog-information", true);
        if (value.startsWith("/") || value.startsWith("file:") || value.startsWith("image:"))
            return value;
        return Quickshell.iconPath(value, true) || Quickshell.iconPath("dialog-information", true);
    }
    function timestampText() {
        if (!root.notification)
            return "";
        const at = NotificationService.receivedAt[Number(root.notification.id)] || Date.now();
        return Qt.formatTime(new Date(at), "hh:mm");
    }
}

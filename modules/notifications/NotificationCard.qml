import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services

// Notification-specific content only: title, body, optional image, actions and
// optional inline reply. The application identity, timestamp and surface are
// owned by the enclosing NotificationGroup so grouped notifications share one
// cohesive card instead of stacking duplicate backgrounds and headers.
ColumnLayout {
    id: root

    property var notification: null
    property bool popupStyle: false
    property bool showDismiss: false
    property bool showTime: false
    property int maxImageHeight: NotificationConfig.centerMaxImageHeight

    readonly property string imageUrl: notification
        ? NotificationService.normalizeSource(notification.image) : ""
    readonly property var visibleActions: actionList(notification)
    property bool replyHadFocus: false

    spacing: 8

    function actionList(item) {
        if (!item || !item.actions)
            return [];
        const actions = item.actions;
        const result = [];
        for (let i = 0; i < actions.length; ++i) {
            const action = actions[i];
            if (action && action.identifier !== "default")
                result.push(action);
        }
        return result;
    }

    // Title row (with optional per-notification dismiss/timestamp for expanded
    // secondary notifications inside a group).
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: root.notification ? String(root.notification.summary || "") : ""
            color: Theme.textBright
            font.family: Theme.uiFontFamily
            font.pixelSize: 15
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            maximumLineCount: root.popupStyle ? 2 : 4
            elide: Text.ElideRight
            textFormat: Text.PlainText
            visible: text.length > 0
        }

        Text {
            visible: root.showTime && root.notification !== null
            text: root.notification
                ? Qt.formatTime(new Date(NotificationService.receivedAt[Number(root.notification.id)] || Date.now()), "hh:mm")
                : ""
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 11
            Layout.alignment: Qt.AlignTop
        }

        NotificationCenterAction {
            visible: root.showDismiss && root.notification !== null
            buttonSize: 24
            iconPixelSize: 13
            cornerRadius: 7
            icon: "\u{F0156}"
            iconColor: Theme.textSecondary
            onActivated: if (root.notification) NotificationService.dismissNotification(root.notification)
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.notification ? String(root.notification.body || "") : ""
        color: Theme.text
        font.family: Theme.uiFontFamily
        font.pixelSize: 13
        lineHeight: 1.08
        wrapMode: Text.Wrap
        maximumLineCount: root.popupStyle ? 4 : 8
        elide: Text.ElideRight
        textFormat: Text.PlainText
        visible: text.length > 0
    }

    // Notification image: only shown once the Image is actually ready, framed
    // in a rounded clipping container with its aspect ratio preserved.
    ClippingRectangle {
        id: imageFrame
        // Keep body images as a bounded thumbnail (SwayNC uses 200x100):
        // scale to the image aspect ratio inside a 200px / maxImageHeight box
        // instead of stretching small icons across the whole card.
        readonly property real aspect: image.implicitWidth > 0 && image.implicitHeight > 0
            ? image.implicitWidth / image.implicitHeight : 16 / 9
        readonly property int frameWidth: Math.round(Math.min(200, root.maxImageHeight * aspect))
        readonly property int frameHeight: Math.round(Math.min(root.maxImageHeight, frameWidth / Math.max(0.01, aspect)))
        Layout.preferredWidth: frameWidth
        Layout.preferredHeight: frameHeight
        visible: root.imageUrl.length > 0 && image.status === Image.Ready
        radius: 10
        color: Theme.overlayElevated

        Image {
            id: image
            anchors.fill: parent
            source: root.imageUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: status === Image.Ready
        }
    }

    Flow {
        Layout.fillWidth: true
        spacing: 8
        visible: actionRepeater.count > 0

        Repeater {
            id: actionRepeater
            model: root.visibleActions

            delegate: Rectangle {
                required property var modelData
                implicitWidth: actionLabel.implicitWidth + 24
                implicitHeight: 30
                radius: 10
                color: actionMouse.containsMouse ? Theme.neutralHover : Theme.overlayElevated
                border.width: 1
                border.color: actionMouse.containsMouse ? Theme.overlayBorder : Theme.neutralBorder

                Text {
                    id: actionLabel
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 220)
                    text: modelData ? String(modelData.text || "Action") : ""
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }

                MouseArea {
                    id: actionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (modelData && modelData.invoke) modelData.invoke()
                }
            }
        }
    }

    // Inline reply (present only when the notification declares support).
    RowLayout {
        visible: root.notification !== null && root.notification.hasInlineReply
        Layout.fillWidth: true
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 36
            radius: 10
            color: Theme.black
            border.width: 1
            border.color: replyInput.activeFocus ? Theme.overlayBorder : Theme.neutralBorder

            TextInput {
                id: replyInput
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text
                selectionColor: Theme.accentSecondary
                selectedTextColor: Theme.black
                font.family: Theme.uiFontFamily
                font.pixelSize: 13
                clip: true
                enabled: !root.popupStyle || NotificationService.centerVisible
                    || NotificationService.popupReplyRequested
                activeFocusOnPress: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !replyInput.text && !replyInput.activeFocus
                    text: root.notification
                        ? String(root.notification.inlineReplyPlaceholder || "Reply…")
                        : "Reply…"
                    color: Theme.textSecondary
                    font: replyInput.font
                }

                onActiveFocusChanged: {
                    if (activeFocus) {
                        root.replyHadFocus = true;
                    } else if (root.replyHadFocus) {
                        root.replyHadFocus = false;
                        if (root.popupStyle && !NotificationService.centerVisible)
                            NotificationService.requestPopupKeyboard(false);
                    }
                }
                Keys.onReturnPressed: submitReply()
                Keys.onEnterPressed: submitReply()
                function submitReply() {
                    if (!root.notification || !replyInput.text.length)
                        return;
                    root.notification.sendInlineReply(replyInput.text);
                    replyInput.text = "";
                    if (root.popupStyle && !NotificationService.centerVisible)
                        NotificationService.requestPopupKeyboard(false);
                }
            }

            // In a non-focusable popup, the first click on the field asks the
            // notification host for on-demand keyboard focus; it never takes
            // focus unless the user explicitly clicks the reply field.
            MouseArea {
                anchors.fill: parent
                visible: root.popupStyle && !NotificationService.centerVisible
                    && !NotificationService.popupReplyRequested
                cursorShape: Qt.IBeamCursor
                onClicked: {
                    NotificationService.requestPopupKeyboard(true);
                    Qt.callLater(function() { replyInput.forceActiveFocus(); });
                }
            }
        }

        Rectangle {
            implicitWidth: 64
            implicitHeight: 36
            radius: 10
            color: sendMouse.containsMouse ? Theme.neutralHover : Theme.overlayElevated
            border.width: 1
            border.color: sendMouse.containsMouse ? Theme.overlayBorder : Theme.neutralBorder
            opacity: replyInput.text.length > 0 ? 1 : 0.55

            Text {
                anchors.centerIn: parent
                text: "Send"
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            MouseArea {
                id: sendMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: replyInput.submitReply()
            }
        }
    }
}

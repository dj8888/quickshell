import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// Session actions only. Battery thresholds and profile selection live in
// their own views, hosted by the same right-side MorphingPanel.
Item {
    id: root

    property real padding: 18
    property real spacing: 8
    property int selectedIndex: 0
    readonly property real contentWidth: Math.max(0, width - padding * 2)
    readonly property int actionColumns: {
        const count = PowerService.sessionActions.length;
        return count > 0 && contentWidth >= count * 72 + (count - 1) * spacing
            ? count : 3;
    }

    focus: true
    Keys.onPressed: function(event) {
        if (PowerService.pendingActionDetails !== null) {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                PowerService.confirmPending();
                event.accepted = true;
            }
            return;
        }
        const count = PowerService.sessionActions.length;
        if (count === 0)
            return;
        if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
            selectedIndex = (selectedIndex + 1) % count;
            event.accepted = true;
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
            selectedIndex = (selectedIndex + count - 1) % count;
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            activateIndex(selectedIndex);
            event.accepted = true;
        } else {
            const shortcuts = { l: "lock", e: "logout", s: "suspend", r: "reboot", d: "poweroff" };
            const actionId = shortcuts[String(event.text || "").toLowerCase()];
            if (actionId && PowerService.actionDetails(actionId)) {
                PowerService.requestAction(actionId);
                event.accepted = true;
            }
        }
    }

    Component.onCompleted: forceActiveFocus()

    Connections {
        target: PowerService
        function onPendingActionDetailsChanged() {
            if (PowerService.pendingActionDetails !== null)
                Qt.callLater(function() { confirmButton.forceActiveFocus(); });
        }
    }

    ColumnLayout {
        id: column
        x: root.padding
        y: root.padding
        width: root.contentWidth
        spacing: 15

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Text {
                text: "⏻"
                color: Theme.text
                font.family: Theme.iconFontFamily
                font.pixelSize: 22
                Layout.alignment: Qt.AlignVCenter
            }
            ColumnLayout {
                spacing: 1
                Text {
                    text: PowerService.pendingActionDetails
                        ? "Confirm " + PowerService.pendingActionDetails.label.toLowerCase()
                        : "Session"
                    color: Theme.textBright
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                Text {
                    visible: PowerService.pendingActionDetails === null
                        && PowerService.sessionDuration.length > 0
                    text: "Running for " + PowerService.sessionDuration
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 12
                }
            }
            Item { Layout.fillWidth: true }
        }

        GridLayout {
            id: actionGrid
            visible: PowerService.pendingActionDetails === null
            Layout.fillWidth: true
            columns: root.actionColumns
            rowSpacing: root.spacing
            columnSpacing: root.spacing

            Repeater {
                id: actionGridRepeater
                model: PowerService.sessionActions
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index
                    readonly property bool hovered: tileMouse.containsMouse
                    readonly property bool selected: index === root.selectedIndex
                    activeFocusOnTab: true
                    Layout.fillWidth: true
                    Layout.minimumWidth: 64
                    Layout.preferredHeight: 76
                    radius: 11
                    color: hovered || selected ? Theme.overlaySelected : "transparent"
                    border.width: selected || activeFocus ? 1 : 0
                    border.color: activeFocus ? Theme.textSecondary : Theme.neutralBorder
                    Keys.onPressed: function(event) {
                        const count = PowerService.sessionActions.length;
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            root.selectedIndex = index;
                            PowerService.requestAction(tile.modelData.id);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
                            root.selectedIndex = (index + 1) % count;
                            actionGridRepeater.itemAt(root.selectedIndex).forceActiveFocus();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
                            root.selectedIndex = (index + count - 1) % count;
                            actionGridRepeater.itemAt(root.selectedIndex).forceActiveFocus();
                            event.accepted = true;
                        }
                    }

                    Behavior on color {
                        ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.icon
                            color: tile.modelData.id === "poweroff" ? Theme.red
                                : tile.modelData.id === "reboot" ? Theme.yellow
                                : Theme.text
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 22
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.label
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }
                    }
                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: root.selectedIndex = index
                        onClicked: PowerService.requestAction(tile.modelData.id)
                    }
                }
            }
        }

        Rectangle {
            id: confirmPanel
            readonly property var details: PowerService.pendingActionDetails
            visible: details !== null
            Layout.fillWidth: true
            radius: 13
            color: Theme.overlayElevated
            border.width: 1
            border.color: details && details.id === "poweroff" ? Theme.red : Theme.yellow
            implicitHeight: confirmColumn.implicitHeight + 24

            ColumnLayout {
                id: confirmColumn
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 11
                RowLayout {
                    spacing: 9
                    Text {
                        text: confirmPanel.details ? confirmPanel.details.icon : ""
                        color: confirmPanel.details && confirmPanel.details.id === "poweroff"
                            ? Theme.red : Theme.yellow
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 19
                    }
                    Text {
                        text: confirmPanel.details
                            ? "Confirm " + confirmPanel.details.label.toLowerCase() + "?" : ""
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                }
                Text {
                    Layout.fillWidth: true
                    text: confirmPanel.details ? confirmPanel.details.description : ""
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: 13
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        id: cancelButton
                        Layout.preferredWidth: cancelLabel.implicitWidth + 28
                        Layout.preferredHeight: 34
                        activeFocusOnTab: true
                        radius: 9
                        color: cancelMouse.containsMouse ? Theme.overlaySelected : "transparent"
                        border.width: 1
                        border.color: activeFocus ? Theme.textSecondary : Theme.overlayBorder
                        Keys.onReturnPressed: function(event) { PowerService.cancelPending(); event.accepted = true; }
                        Keys.onEnterPressed: function(event) { PowerService.cancelPending(); event.accepted = true; }
                        Keys.onSpacePressed: function(event) { PowerService.cancelPending(); event.accepted = true; }
                        Text {
                            id: cancelLabel
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: Theme.text
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: cancelMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerService.cancelPending()
                        }
                    }
                    Rectangle {
                        id: confirmButton
                        Layout.preferredWidth: confirmLabel.implicitWidth + 30
                        Layout.preferredHeight: 34
                        activeFocusOnTab: true
                        radius: 9
                        color: confirmMouse.containsMouse ? Theme.red : Qt.darker(Theme.red, 1.25)
                        border.width: 1
                        border.color: activeFocus ? Theme.textBright : Theme.red
                        Keys.onReturnPressed: function(event) { PowerService.confirmPending(); event.accepted = true; }
                        Keys.onEnterPressed: function(event) { PowerService.confirmPending(); event.accepted = true; }
                        Keys.onSpacePressed: function(event) { PowerService.confirmPending(); event.accepted = true; }
                        Text {
                            id: confirmLabel
                            anchors.centerIn: parent
                            text: confirmPanel.details ? confirmPanel.details.label : "Confirm"
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: confirmMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerService.confirmPending()
                        }
                    }
                }
            }
        }

        Text {
            visible: PowerService.actionError.length > 0
            Layout.fillWidth: true
            text: PowerService.actionError
            textFormat: Text.PlainText
            color: Theme.red
            font.family: Theme.uiFontFamily
            font.pixelSize: 13
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        }
    }

    function activateIndex(index) {
        const actions = PowerService.sessionActions;
        if (index >= 0 && index < actions.length)
            PowerService.requestAction(actions[index].id);
    }
}

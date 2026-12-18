import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: root
    anchors { top: true; left: true; right: true; bottom: true }
    margins { top: 0; left: 0; right: 0; bottom: 0 }
    color: "transparent"
    visible: !LockService.locked && (NotificationService.centerVisible || NotificationService.popupGroups.length > 0)
    focusable: NotificationService.centerVisible
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: NotificationService.centerVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Region mask limits input to only visible notification cards.
    // Hardcoded for up to 4 groups (popupGroups sliced to maxVisiblePopups: 4).
    // itemAt() references will be resolved oncepopupRepeater items are created;
    // if unresolved, the mask defaults to no per-card filtering.
    mask: Region {
        Region {
            item: NotificationService.centerVisible ? centerPanel : popupRepeater.itemAt(0)
            radius: NotificationService.centerVisible ? Theme.overlayRadius : Theme.cardRadius
        }
        Region { item: NotificationService.centerVisible ? null : popupRepeater.itemAt(1); radius: Theme.cardRadius }
        Region { item: NotificationService.centerVisible ? null : popupRepeater.itemAt(2); radius: Theme.cardRadius }
        Region { item: NotificationService.centerVisible ? null : popupRepeater.itemAt(3); radius: Theme.cardRadius }
    }

    Column {
        id: popupColumn
        x: parent.width - NotificationConfig.popupWidth - 16
        y: NotificationConfig.popupTopOffset
        width: NotificationConfig.popupWidth
        spacing: NotificationConfig.popupGap
        visible: !NotificationService.centerVisible && !LockService.locked

        Repeater {
            model: NotificationService.popupGroups
            delegate: NotificationGroup {
                required property var modelData
                width: popupColumn.width
                group: modelData
                popupStyle: true
                expansionEnabled: true
            }
        }
    }

    Rectangle {
        id: centerPanel
        x: parent.width - width - 16
        y: NotificationConfig.centerTopOffset
        width: Math.min(NotificationConfig.centerWidth, parent.width - 32)
        height: Math.min(NotificationConfig.centerHeight, parent.height - y - 16)
        radius: Theme.overlayRadius
        color: Theme.overlaySurface
        border.width: 1
        border.color: Theme.overlayBorder
        visible: NotificationService.centerVisible && !LockService.locked
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: "Notifications"
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayTitleSize
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: NotificationService.activeCount === 1 ? "1 notification" : NotificationService.activeCount + " notifications"
                        color: Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.fontSize
                    }
                }
                Text {
                    text: NotificationService.dndEnabled ? "Do Not Disturb · On" : "Do Not Disturb"
                    color: NotificationService.dndEnabled ? Theme.yellow : Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSize
                    MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.toggleDnd() }
                }
                Text {
                    text: "Clear all"
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSize
                    MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.dismissAll() }
                }
                Text {
                    text: "×"
                    color: Theme.textSecondary
                    font.pixelSize: 21
                    MouseArea { anchors.fill: parent; anchors.margins: -7; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.closeCenter() }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: ["Active", "Recent"]
                    delegate: Text {
                        required property string modelData
                        text: modelData
                        color: (modelData === "Active") === !centerPanel.showHistory ? Theme.textBright : Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.fontSize
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: centerPanel.showHistory = modelData === "Recent"
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Rectangle { width: 1; height: 1; visible: false }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Flickable {
                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: contentColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: contentColumn
                        width: parent.width
                        spacing: 12

                        Repeater {
                            model: centerPanel.showHistory ? [] : NotificationService.groupedNotifications
                            delegate: NotificationGroup {
                                required property var modelData
                                width: contentColumn.width
                                group: modelData
                                expansionEnabled: true
                            }
                        }
                        Repeater {
                            model: centerPanel.showHistory ? NotificationService.recentHistory : []
                            delegate: NotificationHistoryCard {
                                required property var modelData
                                width: contentColumn.width
                                entry: modelData
                            }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: centerPanel.showHistory
                        ? NotificationService.recentHistory.length === 0
                        : NotificationService.groupedNotifications.length === 0
                    text: centerPanel.showHistory ? "No recent notifications" : "You’re all caught up"
                    color: Theme.textSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.fontSize + 1
                }
            }
        }

        property bool showHistory: false
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: NotificationService.centerVisible && !LockService.locked
        onActivated: NotificationService.closeCenter()
    }
}

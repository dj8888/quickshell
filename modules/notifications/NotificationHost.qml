import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Full-screen overlay that hosts both the floating popup stack and the unified
// Notification Center. The window is only mapped while something is visible,
// and its input region is rebuilt from the real card geometry so gaps and the
// transparent area around the cards stay click-through.
PanelWindow {
    id: root

    anchors { top: true; left: true; right: true; bottom: true }
    margins { top: 0; left: 0; right: 0; bottom: 0 }
    color: "transparent"
    visible: !LockService.locked && (NotificationService.centerVisible || NotificationService.popupGroups.length > 0)
    focusable: NotificationService.centerVisible || NotificationService.popupReplyRequested
    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: NotificationService.centerVisible
        ? WlrKeyboardFocus.Exclusive
        : (NotificationService.popupReplyRequested ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    // Dynamic input region. One Region is created for every visible popup group
    // (not a fixed maximum) or for the center panel. Shadow padding is excluded
    // from the mask, so only the real card rectangles receive input.
    property var maskRegions: []
    property bool maskSyncQueued: false

    Component {
        id: maskRegionComponent
        Region {}
    }

    mask: Region {
        regions: root.maskRegions
    }

    function scheduleMaskSync() {
        if (maskSyncQueued)
            return;
        maskSyncQueued = true;
        Qt.callLater(function() {
            root.maskSyncQueued = false;
            root.rebuildMask();
        });
    }

    function rebuildMask() {
        const previous = root.maskRegions;
        const next = [];

        if (root.visible && !LockService.locked) {
            if (NotificationService.centerVisible) {
                next.push(maskRegionComponent.createObject(root, {
                    x: Math.round(centerPanel.x),
                    y: Math.round(centerPanel.y),
                    width: Math.round(centerPanel.width),
                    height: Math.round(centerPanel.height),
                    radius: Theme.overlayRadius
                }));
            } else {
                for (let i = 0; i < popupRepeater.count; ++i) {
                    const item = popupRepeater.itemAt(i);
                    if (!item || !item.visible)
                        continue;
                    // PanelWindow is a window wrapper, not a QQuickItem, so map
                    // to scene coordinates instead of mapping to the root item.
                    const point = item.mapToItem(null, 0, 0);
                    next.push(maskRegionComponent.createObject(root, {
                        x: Math.round(point.x),
                        y: Math.round(point.y),
                        width: Math.round(item.width),
                        height: Math.round(item.height),
                        radius: Theme.cardRadius
                    }));
                }
            }
        }

        root.maskRegions = next;
        for (const region of previous) {
            if (region)
                region.destroy();
        }
    }

    onVisibleChanged: scheduleMaskSync()
    onWidthChanged: scheduleMaskSync()
    onHeightChanged: scheduleMaskSync()
    Component.onCompleted: scheduleMaskSync()

    Connections {
        target: NotificationService
        function onCenterVisibleChanged() { root.scheduleMaskSync(); }
        function onRevisionChanged() { root.scheduleMaskSync(); }
        function onPopupGroupsChanged() { root.scheduleMaskSync(); }
    }

    Connections {
        target: LockService
        function onLockedChanged() { root.scheduleMaskSync(); }
    }

    // ------------------------------------------------------------------
    // Floating popup stack
    // ------------------------------------------------------------------
    Column {
        id: popupColumn
        x: root.width - NotificationConfig.popupWidth - NotificationConfig.popupRightMargin
        y: NotificationConfig.popupTopOffset
        width: NotificationConfig.popupWidth
        spacing: NotificationConfig.popupGap
        visible: !NotificationService.centerVisible && !LockService.locked

        onHeightChanged: root.scheduleMaskSync()
        onYChanged: root.scheduleMaskSync()

        Repeater {
            id: popupRepeater
            model: NotificationService.popupGroups

            delegate: NotificationGroup {
                required property var modelData
                width: popupColumn.width
                group: modelData
                popupStyle: true
                expansionEnabled: true
                onHeightChanged: root.scheduleMaskSync()
                onExpandedChanged: root.scheduleMaskSync()
            }

            onCountChanged: root.scheduleMaskSync()
            onItemAdded: root.scheduleMaskSync()
            onItemRemoved: root.scheduleMaskSync()
        }
    }

    // ------------------------------------------------------------------
    // Unified Notification Center
    // ------------------------------------------------------------------
    Item {
        id: centerPanel
        x: root.width - width - NotificationConfig.centerRightMargin
        y: NotificationConfig.centerTopOffset
        width: Math.min(NotificationConfig.centerWidth, root.width - 32)
        visible: NotificationService.centerVisible && !LockService.locked

        readonly property bool empty: NotificationService.groupedNotifications.length === 0
        readonly property int chromeHeight: NotificationConfig.centerPadding * 2
            + NotificationConfig.centerHeaderHeight
            + NotificationConfig.centerSpacing * 2 + 1
        readonly property int maxBodyHeight: Math.max(
            NotificationConfig.centerEmptyBodyHeight,
            Math.round(root.height * NotificationConfig.centerMaxHeightRatio) - chromeHeight)
        readonly property int bodyHeight: empty
            ? NotificationConfig.centerEmptyBodyHeight
            : Math.min(Math.max(72, listContent.implicitHeight), maxBodyHeight)

        // Height is derived from the real content (or a compact empty state),
        // clamped to a fraction of the output. Nothing binds back to the panel
        // height, so there is no circular sizing loop.
        height: chromeHeight + bodyHeight

        onHeightChanged: root.scheduleMaskSync()
        onYChanged: root.scheduleMaskSync()
        onWidthChanged: root.scheduleMaskSync()

        RectangularShadow {
            anchors.fill: parent
            radius: Theme.overlayRadius
            blur: 26
            spread: 2
            offset: Qt.vector2d(0, 6)
            color: Qt.rgba(0, 0, 0, 0.42)
            antialiasing: true
        }

        Rectangle {
            id: centerSurface
            anchors.fill: parent
            radius: Theme.overlayRadius
            color: Theme.overlaySurface
            border.width: 1
            border.color: Theme.overlayBorder
        }

        ColumnLayout {
            id: centerLayout
            anchors.fill: parent
            anchors.margins: NotificationConfig.centerPadding
            spacing: NotificationConfig.centerSpacing

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: NotificationConfig.centerHeaderHeight

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: actionRow.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: "Notifications"
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: NotificationService.activeCount === 1
                            ? "1 notification"
                            : NotificationService.activeCount + " notifications"
                        color: Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                Row {
                    id: actionRow
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    NotificationCenterAction {
                        icon: NotificationService.dndEnabled ? "\u{F1F6}" : "\u{F0F3}"
                        iconColor: NotificationService.dndEnabled ? Theme.yellow : Theme.text
                        tooltip: NotificationService.dndEnabled ? "Do Not Disturb · On" : "Do Not Disturb"
                        onActivated: NotificationService.toggleDnd()
                    }

                    NotificationCenterAction {
                        icon: "\u{F039F}"
                        iconColor: NotificationService.activeCount > 0 ? Theme.text : Theme.textSecondary
                        tooltip: NotificationService.activeCount > 0 ? "Clear all" : "Nothing to clear"
                        enabled: NotificationService.activeCount > 0
                        onActivated: NotificationService.dismissAll()
                    }

                    NotificationCenterAction {
                        icon: "\u{F0156}"
                        iconColor: Theme.textSecondary
                        tooltip: "Close"
                        onActivated: NotificationService.closeCenter()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.overlayBorder
            }

            Item {
                id: bodyArea
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Flickable {
                    id: list
                    anchors.fill: parent
                    visible: !centerPanel.empty
                    clip: true
                    contentWidth: width
                    contentHeight: listContent.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: listContent
                        width: list.width
                        spacing: 10

                        Repeater {
                            model: NotificationService.groupedNotifications

                            delegate: NotificationGroup {
                                required property var modelData
                                width: listContent.width
                                group: modelData
                                expansionEnabled: true
                                onHeightChanged: root.scheduleMaskSync()
                                onExpandedChanged: root.scheduleMaskSync()
                            }
                        }
                    }
                }

                Item {
                    anchors.fill: parent
                    visible: centerPanel.empty

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, 260)
                        spacing: 8

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 44

                            Image {
                                id: emptyIcon
                                anchors.fill: parent
                                source: Quickshell.iconPath("notification-disabled", true)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                visible: status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: emptyIcon.status !== Image.Ready
                                text: "\u{F0F3}"
                                color: Theme.textSecondary
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 30
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "You're all caught up"
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "New notifications will appear here."
                            color: Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                        }
                    }
                }
            }
        }
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        enabled: NotificationService.centerVisible && !LockService.locked
        onActivated: NotificationService.closeCenter()
    }
}

import QtQuick
import Quickshell
import qs.config
import qs.components

// Themed recursive D-Bus menu popup for one SystemTrayItem. Submenus are
// opened as additional columns inside the same popup using QsMenuEntry handles.
PopupWindow {
    id: root

    property var trayItem: null
    property bool shown: false
    property var menuStack: []
    property Item parentItem: null
    property bool rootMenuEmpty: true
    readonly property bool menuLoading: shown && rootMenuEmpty
    signal menuCloseRequested()

    visible: shown
    grabFocus: true
    color: "transparent"
    implicitWidth: menuCard.implicitWidth
    implicitHeight: menuCard.implicitHeight
    anchor.item: parentItem
    anchor.rect.x: parentItem ? parentItem.width / 2 - implicitWidth / 2 : 0
    anchor.rect.y: parentItem ? parentItem.height + BarConfig.hoverCardGap : 0
    anchor.adjustment: PopupAdjustment.Slide
    onClosed: root.menuCloseRequested()
    onShownChanged: {
        if (shown) {
            rootMenuEmpty = true;
            resetStack();
        } else {
            menuStack = [];
            rootMenuEmpty = true;
        }
    }
    onTrayItemChanged: if (shown) resetStack();

    function resetStack() {
        if (trayItem && trayItem.hasMenu)
            menuStack = [trayItem.menu];
        else
            menuStack = [];
    }
    function hoverEntry(entry, columnIndex) {
        if (!entry || entry.isSeparator || !entry.enabled)
            return;
        let desired = menuStack.slice(0, columnIndex + 1);
        if (entry.hasChildren)
            desired.push(entry);
        if (desired.length === menuStack.length) {
            let same = true;
            for (let i = 0; i < desired.length; ++i) {
                if (desired[i] !== menuStack[i]) {
                    same = false;
                    break;
                }
            }
            if (same)
                return;
        }
        menuStack = desired;
    }

    Rectangle {
        id: menuCard
        anchors.fill: parent
        color: Theme.cardBackground
        radius: Theme.cardRadius
        border.width: Theme.borderWidth
        border.color: Theme.cardBorder

        readonly property int cardPadding: 6
        implicitWidth: Math.max(180, menuRow.implicitWidth + cardPadding * 2)
        implicitHeight: Math.max(36, menuRow.implicitHeight + cardPadding * 2)

        Row {
            id: menuRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: root.menuStack

                delegate: TrayMenuColumn {
                    required property var modelData
                    required property int index
                    handle: modelData
                    columnIndex: index
                    onHoverEntry: function(entry, columnIndex) { root.hoverEntry(entry, columnIndex); }
                    onEntriesUpdated: if (index === 0) root.rootMenuEmpty = entries.length === 0
                    onLeafTriggered: {
                        root.menuCloseRequested();
                    }
                }
            }

            Text {
                visible: root.menuStack.length > 0 && menuLoading
                text: "Loading menu…"
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: 12
                leftPadding: 12
                rightPadding: 12
                topPadding: 8
                bottomPadding: 8
            }
        }
    }
}

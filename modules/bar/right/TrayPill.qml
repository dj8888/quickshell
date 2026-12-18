import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.components

// Independent tray pill. Passive items are filtered out; the pill disappears
// when no Active/NeedsAttention items remain.
Pill {
    id: root

    property bool policyVisible: true
    property var openMenuItem: null

    readonly property var visibleItems: {
        const values = SystemTray.items ? SystemTray.items.values : [];
        const result = [];
        for (const item of values) {
            if (!item)
                continue;
            if (RightBarConfig.filterPassiveTray && item.status === Status.Passive)
                continue;
            result.push(item);
        }
        return result;
    }
    readonly property bool hasVisibleItems: visibleItems.length > 0
    visible: hasVisibleItems && policyVisible

    paddingLeft: RightBarConfig.trayPaddingLeft
    paddingRight: RightBarConfig.trayPaddingRight
    spacing: RightBarConfig.trayItemSpacing

    onVisibleItemsChanged: {
        if (openMenuItem && visibleItems.indexOf(openMenuItem) === -1)
            openMenuItem = null;
    }

    Repeater {
        model: root.visibleItems

        delegate: TrayIcon {
            required property var modelData
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
            trayItem: modelData
            menuOpen: root.openMenuItem === modelData
            onMenuRequested: {
                if (root.openMenuItem === modelData)
                    root.openMenuItem = null;
                else
                    root.openMenuItem = modelData;
            }
            onMenuDismissed: {
                if (root.openMenuItem === modelData)
                    root.openMenuItem = null;
            }
        }
    }
}

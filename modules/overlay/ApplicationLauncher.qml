import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    property string query: ""
    property int selectedIndex: 0
    readonly property var entries: DesktopEntries.applications.values
    readonly property var filtered: filterEntries(query)

    ColumnLayout {
        anchors.fill: parent
        spacing: 14
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Applications"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTitleSize; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text { text: "Type to search · ↑ ↓ · Enter"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
        }
        Rectangle {
            Layout.fillWidth: true
            height: 46
            radius: 13
            color: Theme.overlayElevated
            border.width: search.activeFocus ? 1 : 0
            border.color: Theme.accent
            TextInput {
                id: search
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize + 1
                onTextChanged: { root.query = text; root.selectedIndex = 0; }
                onAccepted: root.launchSelected()
                Keys.onDownPressed: { root.selectedIndex = Math.min(root.filtered.length - 1, root.selectedIndex + 1); event.accepted = true; }
                Keys.onUpPressed: { root.selectedIndex = Math.max(0, root.selectedIndex - 1); event.accepted = true; }
            }
            Text { anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter; text: "Search applications…"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize + 1; visible: search.text.length === 0; enabled: false }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: root.filtered
            currentIndex: root.selectedIndex
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width
                height: 56
                radius: 12
                color: index === root.selectedIndex ? Theme.overlaySelected : (appMouse.containsMouse ? Theme.hoverBackground : "transparent")
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12
                    Image {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon) : ""
                        sourceSize.width: 48
                        sourceSize.height: 48
                        asynchronous: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: modelData.name; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize; elide: Text.ElideRight }
                        Text { text: modelData.genericName || modelData.comment || (modelData.categories || []).slice(0, 2).join(" · "); color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize; elide: Text.ElideRight }
                    }
                    Text { text: "↵"; color: Theme.textSecondary; font.pixelSize: 14; visible: index === root.selectedIndex }
                }
                MouseArea {
                    id: appMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.selectedIndex = index
                    onClicked: root.launchEntry(modelData)
                }
            }
            Text {
                anchors.centerIn: parent
                text: "No matching applications"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize
                visible: root.filtered.length === 0
            }
        }
    }

    Component.onCompleted: search.forceActiveFocus()

    function filterEntries(text) {
        const needle = String(text || "").toLowerCase().trim();
        const source = root.entries.slice();
        if (!needle) return source.sort((a, b) => a.name.localeCompare(b.name)).slice(0, 60);
        return source.map(entry => ({ entry: entry, score: matchScore(entry, needle) }))
            .filter(item => item.score >= 0)
            .sort((a, b) => a.score - b.score || a.entry.name.localeCompare(b.entry.name))
            .slice(0, 60).map(item => item.entry);
    }
    function matchScore(entry, needle) {
        const fields = [entry.name, entry.genericName, entry.comment, (entry.categories || []).join(" "), (entry.keywords || []).join(" ")];
        const all = fields.join(" ").toLowerCase();
        if (all.includes(needle)) return all.indexOf(needle) + Math.max(0, all.length - needle.length) * 0.0001;
        let position = 0;
        for (const char of needle) {
            position = all.indexOf(char, position);
            if (position < 0) return -1;
            position++;
        }
        return 1000 + all.length;
    }
    function launchSelected() { if (filtered.length) launchEntry(filtered[Math.max(0, selectedIndex)]); }
    function launchEntry(entry) { entry.execute(); OverlayManager.close(); }
}

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.services

Item {
    id: root
    property string query: ""
    property int selectedIndex: 0
    property var entries: []
    readonly property var filtered: filterEntries()

    FileView {
        id: emojiSource
        path: "/home/dj/.config/hypr/scripts/wofi-emoji"
        onTextChanged: root.entries = root.parseEmojiData(emojiSource.text())
    }
    Process { id: insertEmoji }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Emoji"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTitleSize; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text { text: "Arrow keys · Enter"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
        }
        Rectangle {
            Layout.fillWidth: true
            height: 42
            radius: 12
            color: Theme.black
            TextInput {
                id: queryInput
                anchors.fill: parent
                anchors.margins: 12
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize
                onTextChanged: { root.query = text; root.selectedIndex = 0; }
                Keys.onPressed: function(event) {
                    if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                        root.moveSelection(event.key);
                        event.accepted = true;
                    }
                }
                Keys.onReturnPressed: if (root.filtered.length) root.choose(root.filtered[root.selectedIndex].emoji)
                Component.onCompleted: forceActiveFocus()
            }
            Text { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "Search emoji names…"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize; visible: queryInput.text.length === 0; enabled: false }
        }
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: 70
            cellHeight: 68
            model: root.filtered
            currentIndex: root.selectedIndex
            activeFocusOnTab: true
            Keys.onPressed: function(event) {
                if (root.filtered.length === 0)
                    return;
                if (![Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key))
                    return;
                root.moveSelection(event.key);
                event.accepted = true;
            }
            Keys.onReturnPressed: function(event) {
                if (root.filtered.length > 0)
                    root.choose(root.filtered[root.selectedIndex].emoji);
                event.accepted = true;
            }
            Keys.onSpacePressed: function(event) {
                if (root.filtered.length > 0)
                    root.choose(root.filtered[root.selectedIndex].emoji);
                event.accepted = true;
            }
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: 52
                height: 52
                radius: 11
                    color: index === root.selectedIndex && grid.activeFocus ? Theme.overlaySelected : (emojiMouse.containsMouse ? Theme.hoverBackground : "transparent")
                Column {
                    anchors.centerIn: parent
                        spacing: 2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.emoji; font.pixelSize: 27 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: Theme.textSecondary; font.family: Theme.uiFontFamily; font.pixelSize: 9; elide: Text.ElideRight; width: 64; horizontalAlignment: Text.AlignHCenter }
                }
                MouseArea { id: emojiMouse; anchors.fill: parent; hoverEnabled: true; onEntered: root.selectedIndex = index; onClicked: root.choose(modelData.emoji) }
            }
            Text { anchors.centerIn: parent; visible: root.filtered.length === 0; text: "No matching emoji"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
        }
    }

    onSelectedIndexChanged: {
        if (filtered.length > 0)
            grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function moveSelection(key) {
        if (filtered.length === 0)
            return;
        const columns = Math.max(1, Math.floor(grid.width / grid.cellWidth));
        let next = selectedIndex;
        if (key === Qt.Key_Right) next += 1;
        else if (key === Qt.Key_Left) next -= 1;
        else if (key === Qt.Key_Down) next += columns;
        else if (key === Qt.Key_Up) next -= columns;
        selectedIndex = Math.max(0, Math.min(filtered.length - 1, next));
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function parseEmojiData(source) {
        const marker = "### DATA ###";
        const index = source.indexOf(marker);
        if (index < 0) return [];
        const rows = [];
        for (const line of source.slice(index + marker.length).split("\n")) {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 2 || parts[0].startsWith("#")) continue;
            rows.push({ emoji: parts[0], name: parts.slice(1).join(" ").toLowerCase() });
        }
        return rows;
    }
    function filterEntries() {
        const needle = query.toLowerCase().trim();
        return entries.filter(entry => !needle || entry.name.includes(needle)).slice(0, 500);
    }
    function choose(value) {
        insertEmoji.command = ["sh", "-c", "wl-copy \"$1\" && wtype \"$1\"", "qs-emoji", value];
        insertEmoji.running = true;
        OverlayManager.close();
    }
}

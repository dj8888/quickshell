import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.config
import qs.components
import qs.services

Item {
    id: root
    property string query: ""
    property string category: "All"
    property int selectedIndex: 0
    property var entries: []
    readonly property var filtered: filterEntries()

    FileView {
        id: emojiSource
        path: "/home/dj/.config/hypr/scripts/wofi-emoji"
        onTextChanged: root.entries = root.parseEmojiData(text)
    }
    Process { id: insertEmoji }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Emoji"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTitleSize; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text { text: "Choose to copy and insert"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: ["All", "Faces", "Nature", "Food", "Travel", "Objects", "Symbols"]
                OverlayButton { required property string modelData; label: modelData; selected: root.category === modelData; onClicked: root.category = modelData }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            height: 42
            radius: 12
            color: Theme.overlayElevated
            TextInput {
                id: queryInput
                anchors.fill: parent
                anchors.margins: 12
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize
                onTextChanged: root.query = text
                Keys.onDownPressed: { root.selectedIndex = Math.min(root.filtered.length - 1, root.selectedIndex + 7); event.accepted = true; }
                Keys.onUpPressed: { root.selectedIndex = Math.max(0, root.selectedIndex - 7); event.accepted = true; }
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
            cellWidth: 58
            cellHeight: 60
            model: root.filtered
            currentIndex: root.selectedIndex
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: 52
                height: 52
                radius: 11
                color: index === root.selectedIndex ? Theme.overlaySelected : (emojiMouse.containsMouse ? Theme.hoverBackground : "transparent")
                Column {
                    anchors.centerIn: parent
                    spacing: 0
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.emoji; font.pixelSize: 25 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: Theme.textSecondary; font.pixelSize: 8; elide: Text.ElideRight; width: 48; horizontalAlignment: Text.AlignHCenter }
                }
                MouseArea { id: emojiMouse; anchors.fill: parent; hoverEnabled: true; onEntered: root.selectedIndex = index; onClicked: root.choose(modelData.emoji) }
            }
            Text { anchors.centerIn: parent; visible: root.filtered.length === 0; text: "No matching emoji"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
        }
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
        return entries.filter(entry => {
            if (needle && !entry.name.includes(needle)) return false;
            if (category === "All") return true;
            const term = category.toLowerCase();
            return entry.name.includes(term) || (category === "Faces" && /face|smile|laugh|eye|mouth|emotion/.test(entry.name))
                || (category === "Nature" && /plant|flower|tree|animal|bird|fish|weather|moon|sun/.test(entry.name))
                || (category === "Food" && /food|drink|fruit|vegetable|meal|bread|coffee/.test(entry.name))
                || (category === "Travel" && /vehicle|travel|place|building|transport|airplane/.test(entry.name))
                || (category === "Objects" && /object|tool|computer|phone|book|light|music/.test(entry.name))
                || (category === "Symbols" && /symbol|heart|arrow|sign|number|keycap/.test(entry.name));
        }).slice(0, 500);
    }
    function choose(value) {
        insertEmoji.command = ["sh", "-c", "wl-copy \"$1\" && wtype \"$1\"", "qs-emoji", value];
        insertEmoji.running = true;
        OverlayManager.close();
    }
}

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
                onTextChanged: {
                    root.query = text;
                    root.selectedIndex = 0;
                    grid.positionViewAtIndex(0, GridView.Beginning);
                }
                Keys.onPressed: function(event) {
                    if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                        root.moveSelection(event.key);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (root.filtered.length > 0)
                            root.choose(root.filtered[root.selectedIndex].emoji);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        OverlayManager.close();
                        event.accepted = true;
                    }
                }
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
            activeFocusOnTab: false
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                required property int index
                width: 52
                height: 52
                radius: 11
                color: index === root.selectedIndex ? Theme.overlaySelected : (emojiMouse.containsMouse ? Theme.hoverBackground : "transparent")
                Behavior on color { ColorAnimation { duration: Theme.fastDuration } }
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.emoji; font.pixelSize: 27 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; color: Theme.textSecondary; font.family: Theme.uiFontFamily; font.pixelSize: 9; elide: Text.ElideRight; width: 64; horizontalAlignment: Text.AlignHCenter }
                }
                MouseArea {
                    id: emojiMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.selectedIndex = index;
                        root.choose(modelData.emoji);
                    }
                }
            }
            Text { anchors.centerIn: parent; visible: root.filtered.length === 0; text: "No matching emoji"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
        }
    }

    onSelectedIndexChanged: {
        if (filtered.length <= 0)
            return;
        const clamped = Math.max(0, Math.min(selectedIndex, filtered.length - 1));
        if (clamped !== selectedIndex) {
            selectedIndex = clamped;
            return;
        }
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
        const clamped = Math.max(0, Math.min(filtered.length - 1, next));
        if (clamped !== selectedIndex)
            selectedIndex = clamped;
        else
            grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function parseEmojiData(source) {
        const text = String(source || "");
        // Match the delimiter as a complete line. The script also contains the
        // marker inside its own sed expression above the real data block.
        const match = /^### DATA ###[ \t]*\r?$/m.exec(text);
        if (!match)
            return [];
        const rows = [];
        const body = text.slice(match.index + match[0].length);
        for (const rawLine of body.split(/\r?\n/)) {
            const line = rawLine.trim();
            if (!line || /^#(?:\s|$)/.test(line))
                continue;
            const splitAt = line.search(/\s/);
            if (splitAt <= 0)
                continue;
            const emoji = line.slice(0, splitAt);
            const name = line.slice(splitAt).trim().toLowerCase();
            if (!name || !isEmojiToken(emoji))
                continue;
            rows.push({ emoji: emoji, name: name });
        }
        return rows;
    }

    function isEmojiToken(token) {
        if (!token)
            return false;
        const cps = [];
        for (let i = 0; i < token.length;) {
            const cp = token.codePointAt(i);
            cps.push(cp);
            i += cp > 0xFFFF ? 2 : 1;
        }
        if (cps.length === 0)
            return false;

        // Keycap sequences: [0-9#*] + optional variation selector + U+20E3.
        if (cps[cps.length - 1] === 0x20E3) {
            if (cps.length < 2 || cps.length > 3)
                return false;
            const base = cps[0];
            const baseValid = (base >= 0x30 && base <= 0x39) || base === 0x23 || base === 0x2A;
            if (!baseValid)
                return false;
            for (let i = 1; i < cps.length - 1; ++i) {
                if (cps[i] !== 0xFE0F && cps[i] !== 0xFE0E)
                    return false;
            }
            return true;
        }

        let hasEmojiBase = false;
        let regionalIndicators = 0;
        for (const cp of cps) {
            if (cp === 0x200D || cp === 0xFE0F || cp === 0xFE0E)
                continue;
            if (cp >= 0x1F3FB && cp <= 0x1F3FF)
                continue;
            if (cp >= 0xE0020 && cp <= 0xE007F)
                continue;
            if (cp >= 0x1F1E6 && cp <= 0x1F1FF) {
                regionalIndicators += 1;
                hasEmojiBase = true;
                continue;
            }
            if (isEmojiBaseCodePoint(cp)) {
                hasEmojiBase = true;
                continue;
            }
            return false;
        }
        if (!hasEmojiBase)
            return false;
        if (cps[0] === 0x200D || cps[cps.length - 1] === 0x200D)
            return false;
        if (regionalIndicators > 0 && (regionalIndicators % 2) !== 0)
            return false;
        return true;
    }

    function isEmojiBaseCodePoint(cp) {
        return (cp >= 0x1F000 && cp <= 0x1FAFF)
            || (cp >= 0x2600 && cp <= 0x27BF)
            || (cp >= 0x2300 && cp <= 0x23FF)
            || (cp >= 0x2190 && cp <= 0x21FF)
            || (cp >= 0x2B00 && cp <= 0x2BFF)
            || (cp >= 0x25A0 && cp <= 0x25FF)
            || (cp >= 0x2900 && cp <= 0x297F)
            || cp === 0x00A9 || cp === 0x00AE || cp === 0x203C || cp === 0x2049
            || cp === 0x2122 || cp === 0x2139 || cp === 0x24C2
            || cp === 0x3030 || cp === 0x303D || cp === 0x3297 || cp === 0x3299;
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

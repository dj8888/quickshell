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
    readonly property var filtered: entries.filter(entry => !query || entry.preview.toLowerCase().includes(query.toLowerCase()))

    Process {
        id: historyProcess
        command: ["cliphist", "list"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.entries = root.parseHistory(text) }
    }
    Process { id: decodeProcess }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Clipboard"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTitleSize; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            Text { text: "Select an item to copy"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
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
                onAccepted: root.copySelected()
                Keys.onPressed: function(event) {
                    if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                        root.moveSelection(event.key);
                        event.accepted = true;
                    }
                }
                Component.onCompleted: forceActiveFocus()
            }
            Text { anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "Filter recent clipboard history…"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize; visible: queryInput.text.length === 0; enabled: false }
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 4
            model: root.filtered
            currentIndex: root.selectedIndex
            activeFocusOnTab: root.filtered.length > 0
            Keys.onPressed: function(event) {
                if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                    root.moveSelection(event.key);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    root.copySelected();
                    event.accepted = true;
                }
            }
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: list.width
                height: 52
                radius: 11
                color: index === root.selectedIndex ? Theme.overlaySelected : (clipMouse.containsMouse ? Theme.hoverBackground : "transparent")
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    Text { text: modelData.isImage ? "▧" : "▤"; color: Theme.textSecondary; font.pixelSize: 18 }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.preview
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.overlayTextSize
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                    Text { text: modelData.isImage ? "Image" : "Copy"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
                }
                MouseArea { id: clipMouse; anchors.fill: parent; hoverEnabled: true; onEntered: root.selectedIndex = index; onClicked: root.copyEntry(modelData) }
            }
            Text { anchors.centerIn: parent; visible: root.filtered.length === 0; text: "Clipboard history is empty"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
        }
    }

    function parseHistory(output) {
        const rows = [];
        for (const line of String(output).split("\n")) {
            if (!line) continue;
            const tab = line.indexOf("\t");
            const space = line.indexOf(" ");
            const splitAt = tab >= 0 ? tab : space;
            if (splitAt < 0) continue;
            const id = line.slice(0, splitAt).trim();
            const preview = line.slice(splitAt + 1).trim();
            if (!/^\d+$/.test(id)) continue;
            rows.push({ id: id, preview: preview || "(empty)", isImage: /image|binary data/i.test(preview) });
        }
        return rows;
    }
    function moveSelection(key) {
        if (filtered.length === 0)
            return;
        if (key === Qt.Key_Up || key === Qt.Key_Left)
            selectedIndex = Math.max(0, selectedIndex - 1);
        else
            selectedIndex = Math.min(filtered.length - 1, selectedIndex + 1);
        list.positionViewAtIndex(selectedIndex, ListView.Contain);
    }
    function copyEntry(entry) {
        decodeProcess.command = ["sh", "-c", "cliphist decode \"$1\" | wl-copy", "qs-clipboard", entry.id];
        decodeProcess.running = true;
        OverlayManager.close();
    }
    function copySelected() { if (filtered.length) copyEntry(filtered[Math.max(0, selectedIndex)]); }
}

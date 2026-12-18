import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.config
import qs.services

Item {
    id: root
    property string query: ""
    property string selectedPath: ""
    property string currentPath: ""
    FolderListModel {
        id: wallpapers
        folder: "file:///home/dj/Pictures/wallpapers"
        nameFilters: root.query ? ["*" + root.query + "*.*"] : ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.mp4", "*.webm", "*.mkv"]
        showDirs: false
        showFiles: true
        sortField: FolderListModel.Name
    }
    FileView {
        id: wallpaperState
        path: "/home/dj/.config/hypr/wallpaper_state"
        onTextChanged: root.currentPath = root.readCurrent(text)
    }
    Process { id: applyWallpaper }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Text { text: "Wallpapers"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTitleSize; font.weight: Font.DemiBold }
            Item { Layout.fillWidth: true }
            TextInput {
                Layout.preferredWidth: 230
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize
                onTextChanged: root.query = text
                Component.onCompleted: forceActiveFocus()
            }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Filter wallpapers"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize; visible: parent.children[2].text.length === 0; enabled: false }
        }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16
            GridView {
                id: grid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: 172
                cellHeight: 116
                model: wallpapers
                delegate: Rectangle {
                    required property string fileName
                    required property url fileUrl
                    required property string filePath
                    width: 160
                    height: 104
                    radius: 12
                    color: root.selectedPath === filePath ? Theme.overlaySelected : (wallMouse.containsMouse ? Theme.hoverBackground : Theme.overlayElevated)
                    border.width: root.currentPath.endsWith(fileName) ? 2 : root.selectedPath === filePath ? 1 : 0
                    border.color: root.currentPath.endsWith(fileName) ? Theme.green : Theme.accent
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: fileUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: 320
                        sourceSize.height: 210
                    }
                    Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 29; color: "#CC000000" }
                    Text { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 7; text: fileName; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize; elide: Text.ElideMiddle }
                    MouseArea { id: wallMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.selectedPath = filePath; onDoubleClicked: root.applySelected() }
                }
                Text { anchors.centerIn: parent; visible: wallpapers.count === 0; text: "No wallpapers found"; color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
            }
            ColumnLayout {
                Layout.preferredWidth: 190
                Layout.fillHeight: true
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 14
                    color: Theme.overlayElevated
                    clip: true
                    Image { anchors.fill: parent; source: root.selectedPath ? "file://" + root.selectedPath : ""; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true }
                    Text { anchors.centerIn: parent; text: "Select an image"; color: Theme.textSecondary; visible: !root.selectedPath; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize }
                }
                Text { Layout.fillWidth: true; text: root.selectedPath.split("/").pop(); color: Theme.textSecondary; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayMutedSize; elide: Text.ElideMiddle }
                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 11
                    color: Theme.overlaySelected
                    Text { anchors.centerIn: parent; text: "Apply wallpaper"; color: Theme.textBright; font.family: Theme.fontFamily; font.pixelSize: Theme.overlayTextSize }
                    MouseArea { anchors.fill: parent; enabled: !!root.selectedPath; onClicked: root.applySelected() }
                }
            }
        }
    }

    function readCurrent(state) {
        const mode = /MODE="([^"]+)"/.exec(state);
        const key = mode && mode[1] === "live" ? "LIVE_WALLPAPER" : "STATIC_WALLPAPER";
        const match = new RegExp(key + '="([^\\"]+)"').exec(state);
        return match ? match[1] : "";
    }
    function applySelected() {
        if (!selectedPath) return;
        const script = 'source "$HOME/.config/hypr/scripts/wallpaper_common.sh"; read_state; selected="$1"; type=$(detect_type "$selected"); if [[ "$type" == live ]]; then apply_live "$selected"; MODE=live; LIVE_WALLPAPER="$selected"; else apply_static "$selected"; MODE=static; STATIC_WALLPAPER="$selected"; fi; write_state';
        applyWallpaper.command = ["bash", "-c", script, "qs-wallpaper", selectedPath];
        applyWallpaper.running = true;
        OverlayManager.close();
    }
}

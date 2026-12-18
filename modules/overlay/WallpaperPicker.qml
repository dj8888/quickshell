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
    property string applyError: ""
    property int selectedIndex: 0
    property bool applying: false

    FolderListModel {
        id: wallpapers
        folder: "file:///home/dj/Pictures/wallpapers"
        nameFilters: root.query
            ? ["*" + root.query + "*.*"]
            : ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.svg", "*.gif", "*.mp4", "*.webm", "*.mkv", "*.avi", "*.mov"]
        showDirs: false
        showFiles: true
        sortField: FolderListModel.Name
        onCountChanged: {
            root.selectedIndex = count > 0 ? Math.max(0, Math.min(root.selectedIndex, count - 1)) : 0;
            Qt.callLater(root.syncSelection);
        }
    }

    FileView {
        id: wallpaperState
        path: "/home/dj/.config/hypr/wallpaper_state"
        onTextChanged: root.currentPath = root.readCurrent(wallpaperState.text())
    }

    Process {
        id: applyWallpaper
        stderr: StdioCollector { id: applyWallpaperError }
        onExited: function(exitCode, exitStatus) {
            root.applying = false;
            if (exitCode === 0) {
                root.currentPath = root.selectedPath;
                OverlayManager.close();
            } else {
                root.applyError = applyWallpaperError.text.trim() || "Wallpaper could not be applied.";
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Wallpapers"
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTitleSize
                font.weight: Font.DemiBold
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 250
                Layout.preferredHeight: 40
                radius: 11
                color: Theme.black
                border.width: wallpaperQuery.activeFocus ? 1 : 0
                border.color: Theme.neutralBorder
                TextInput {
                    id: wallpaperQuery
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textBright
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.overlayTextSize
                    onTextChanged: {
                        root.query = text;
                        root.selectedIndex = 0;
                        root.selectedPath = "";
                        root.applyError = "";
                    }
                    Keys.onPressed: function(event) {
                        if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                            root.moveSelection(event.key);
                            event.accepted = true;
                        }
                    }
                    Keys.onReturnPressed: function(event) {
                        root.applySelected();
                        event.accepted = true;
                    }
                    Component.onCompleted: forceActiveFocus()
                }
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search wallpapers…"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.overlayTextSize
                    visible: wallpaperQuery.text.length === 0
                    enabled: false
                }
            }
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: 196
            cellHeight: 128
            model: wallpapers
            currentIndex: root.selectedIndex
            activeFocusOnTab: wallpapers.count > 0

            Keys.onPressed: function(event) {
                if (wallpapers.count === 0)
                    return;
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.applySelected();
                    event.accepted = true;
                    return;
                }
                if (![Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key))
                    return;
                root.moveSelection(event.key);
                event.accepted = true;
            }

            delegate: Rectangle {
                required property string fileName
                required property url fileUrl
                required property string filePath
                required property int index

                width: 184
                height: 116
                radius: 11
                color: Theme.black
                border.width: root.currentPath === filePath ? 2
                    : (root.selectedPath === filePath || (grid.activeFocus && index === root.selectedIndex)) ? 1 : 0
                border.color: root.currentPath === filePath ? Theme.green : Theme.textSecondary
                clip: true

                Image {
                    anchors.fill: parent
                    source: fileUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    sourceSize.width: 368
                    sourceSize.height: 232
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 27
                    color: "#CC000000"
                }
                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 7
                    text: fileName
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.overlayMutedSize
                    elide: Text.ElideMiddle
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.selectedIndex = index
                    onClicked: {
                        root.selectedIndex = index;
                        root.selectedPath = filePath;
                        root.applyError = "";
                        grid.forceActiveFocus();
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: wallpapers.count === 0
                text: root.query.length > 0 ? "No matching wallpapers" : "No wallpapers found"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTextSize
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.applyError.length > 0 || root.applying
            text: root.applying ? "Applying wallpaper…" : root.applyError
            color: root.applyError.length > 0 ? Theme.red : Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: Theme.overlayMutedSize
            elide: Text.ElideRight
        }
    }

    function syncSelection() {
        if (wallpapers.count <= 0) {
            selectedPath = "";
            return;
        }
        selectedPath = wallpapers.get(selectedIndex, "filePath") || "";
    }

    function moveSelection(key) {
        if (wallpapers.count === 0)
            return;
        const columns = Math.max(1, Math.floor(grid.width / grid.cellWidth));
        let next = selectedIndex;
        if (key === Qt.Key_Right) next += 1;
        else if (key === Qt.Key_Left) next -= 1;
        else if (key === Qt.Key_Down) next += columns;
        else if (key === Qt.Key_Up) next -= columns;
        selectedIndex = Math.max(0, Math.min(wallpapers.count - 1, next));
        syncSelection();
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function readCurrent(state) {
        const mode = /MODE="([^"]+)"/.exec(state);
        const key = mode && mode[1] === "live" ? "LIVE_WALLPAPER" : "STATIC_WALLPAPER";
        const match = new RegExp(key + '="([^\\"]+)"').exec(state);
        return match ? match[1] : "";
    }

    function applySelected() {
        if (wallpapers.count === 0 || applying)
            return;
        syncSelection();
        if (!selectedPath)
            return;

        const script = 'source "$HOME/.config/hypr/scripts/wallpaper_common.sh"; read_state; selected="$1"; type=$(detect_type "$selected"); if [[ "$type" == live ]]; then apply_live "$selected"; MODE=live; LIVE_WALLPAPER="$selected"; else apply_static "$selected"; MODE=static; STATIC_WALLPAPER="$selected"; fi; write_state';
        applyError = "";
        applying = true;
        applyWallpaper.command = ["bash", "-c", script, "qs-wallpaper", selectedPath];
        applyWallpaper.running = true;
    }
}

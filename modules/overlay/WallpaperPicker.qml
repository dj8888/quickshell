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
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Text {
                text: "Wallpapers"
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.overlayTitleSize
                font.weight: Font.DemiBold
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 260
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
                        grid.positionViewAtIndex(0, GridView.Beginning);
                    }
                    Keys.onPressed: function(event) {
                        if ([Qt.Key_Up, Qt.Key_Left, Qt.Key_Down, Qt.Key_Right].includes(event.key)) {
                            root.moveSelection(event.key);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Escape) {
                            OverlayManager.close();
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
            readonly property int columns: Math.max(1, Math.floor(Math.max(1, width) / 205))
            cellWidth: width > 0 ? width / columns : 1
            cellHeight: Math.round(cellWidth * 0.68)
            cacheBuffer: cellHeight * 2
            model: wallpapers
            currentIndex: root.selectedIndex
            activeFocusOnTab: wallpapers.count > 0
            boundsBehavior: Flickable.StopAtBounds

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

            delegate: Item {
                id: tile
                required property string fileName
                required property url fileUrl
                required property string filePath
                required property int index

                readonly property bool isVideo: root.isVideoFile(fileName)
                readonly property bool isLive: root.isLiveFile(fileName)
                readonly property bool isApplied: root.currentPath === filePath
                readonly property bool isSelected: index === root.selectedIndex

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    id: card
                    anchors.fill: parent
                    anchors.margins: 6
                    radius: 13
                    color: Theme.overlayElevated
                    clip: true

                    Image {
                        anchors.fill: parent
                        visible: !tile.isVideo
                        source: tile.isVideo ? "" : tile.fileUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: Math.max(1, Math.round(card.width * 2))
                        sourceSize.height: Math.max(1, Math.round(card.height * 2))
                    }

                    // Video wallpapers cannot render through Image; use a
                    // deliberate thumbnail instead of a broken image frame.
                    Item {
                        anchors.fill: parent
                        visible: tile.isVideo

                        Rectangle {
                            anchors.centerIn: parent
                            width: 46
                            height: 46
                            radius: width / 2
                            color: Theme.overlaySelected
                            border.width: 1
                            border.color: Theme.overlayBorder

                            Text {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 1
                                text: "󰐊"
                                color: Theme.accent
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 22
                            }
                        }
                    }

                    // Filename scrim and label.
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 38
                        color: Theme.black
                        opacity: 0.8
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.bottomMargin: 9
                        text: tile.fileName
                        color: Theme.textBright
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayMutedSize + 1
                        font.weight: Font.Medium
                        elide: Text.ElideMiddle
                        maximumLineCount: 1
                    }

                    // Live/video indicator.
                    Item {
                        visible: tile.isLive
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 8
                        width: liveChip.implicitWidth + 14
                        height: 20

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: Theme.black
                            opacity: 0.78
                            border.width: 1
                            border.color: Theme.overlayBorder
                        }
                        Row {
                            id: liveChip
                            anchors.centerIn: parent
                            spacing: 5
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 5
                                height: 5
                                radius: width / 2
                                color: Theme.accent
                            }
                            Text {
                                text: "LIVE"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.5
                            }
                        }
                    }

                    // Applied-state badge.
                    Item {
                        visible: tile.isApplied
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 8
                        width: appliedLabel.implicitWidth + 14
                        height: 20

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            color: Theme.black
                            opacity: 0.82
                            border.width: 1
                            border.color: Theme.green
                        }
                        Text {
                            id: appliedLabel
                            anchors.centerIn: parent
                            text: "✓ APPLIED"
                            color: Theme.green
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.4
                        }
                    }

                    // Hover wash.
                    Rectangle {
                        anchors.fill: parent
                        color: Theme.hoverBackground
                        visible: hoverArea.containsMouse && !tile.isSelected
                    }

                    // Selection/applied outline sits above the artwork.
                    Rectangle {
                        anchors.fill: parent
                        radius: card.radius
                        color: "transparent"
                        border.width: tile.isSelected || tile.isApplied
                            ? 2
                            : (hoverArea.containsMouse ? 1 : 0)
                        border.color: tile.isSelected
                            ? Theme.accent
                            : (tile.isApplied ? Theme.green : Theme.neutralBorder)
                        Behavior on border.color { ColorAnimation { duration: Theme.fastDuration } }
                    }

                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.selectedIndex = index;
                            root.syncSelection();
                            root.applyError = "";
                            grid.forceActiveFocus();
                        }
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

    onSelectedIndexChanged: {
        if (wallpapers.count <= 0)
            return;
        syncSelection();
        grid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function syncSelection() {
        if (wallpapers.count <= 0) {
            selectedPath = "";
            return;
        }
        selectedIndex = Math.max(0, Math.min(selectedIndex, wallpapers.count - 1));
        selectedPath = wallpapers.get(selectedIndex, "filePath") || "";
    }

    function moveSelection(key) {
        if (wallpapers.count === 0)
            return;
        const columns = Math.max(1, grid.columns);
        let next = selectedIndex;
        if (key === Qt.Key_Right) next += 1;
        else if (key === Qt.Key_Left) next -= 1;
        else if (key === Qt.Key_Down) next += columns;
        else if (key === Qt.Key_Up) next -= columns;
        const clamped = Math.max(0, Math.min(wallpapers.count - 1, next));
        if (clamped === selectedIndex) {
            syncSelection();
            grid.positionViewAtIndex(selectedIndex, GridView.Contain);
        } else {
            selectedIndex = clamped;
        }
    }

    function isVideoFile(name) {
        return /\.(mp4|webm|mkv|avi|mov)$/i.test(String(name || ""));
    }

    function isLiveFile(name) {
        return root.isVideoFile(name) || /\.gif$/i.test(String(name || ""));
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

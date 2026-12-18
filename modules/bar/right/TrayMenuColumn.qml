import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

// One column of a D-Bus tray menu, built on Quickshell's native QsMenuOpener.
Item {
    id: root

    property var handle: null
    property int columnIndex: 0
    signal hoverEntry(var entry, int columnIndex)
    signal leafTriggered()
    signal entriesUpdated()

    readonly property var entries: opener.children ? opener.children.values : []
    onEntriesChanged: root.entriesUpdated()
    implicitWidth: 224
    implicitHeight: Math.min(column.implicitHeight, RightBarConfig.trayMenuMaxHeight - 12)

    QsMenuOpener {
        id: opener
        menu: root.handle
    }

    Rectangle {
        visible: root.columnIndex > 0
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 1
        color: Theme.overlayBorder
    }

    Flickable {
        id: flickable
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column
            width: flickable.width
            spacing: 1

            Repeater {
                model: root.entries

                delegate: Item {
                    id: row

                    required property var modelData
                    readonly property var entry: modelData
                    readonly property bool separator: entry.isSeparator
                    readonly property bool usable: !separator && entry.enabled

                    width: column.width
                    height: separator ? 9 : 30

                    Rectangle {
                        visible: row.separator
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        height: 1
                        color: Theme.overlayBorder
                    }

                    Rectangle {
                        visible: !row.separator
                        anchors.fill: parent
                        anchors.leftMargin: 3
                        anchors.rightMargin: 3
                        radius: 8
                        color: rowMouse.containsMouse && row.usable ? Theme.hoverBackground : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic } }
                    }

                    RowLayout {
                        visible: !row.separator
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 7

                        Item {
                            visible: row.entry.buttonType !== QsMenuButtonType.None
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 18

                            Text {
                                anchors.centerIn: parent
                                text: row.entry.checkState === Qt.Checked
                                    ? "󰄬"
                                    : (row.entry.buttonType === QsMenuButtonType.RadioButton ? "○" : "󰄱")
                                color: row.entry.checkState === Qt.Checked ? Theme.accent : Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                        }

                        Image {
                            visible: row.entry.icon.length > 0
                            source: row.entry.icon
                            sourceSize.width: 14
                            sourceSize.height: 14
                            smooth: true
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: row.entry.text.length > 0 ? row.entry.text : " "
                            color: row.usable ? Theme.text : Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: row.entry.hasChildren
                            text: "❯"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: !row.separator
                        enabled: !row.separator
                        acceptedButtons: Qt.LeftButton
                        cursorShape: row.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onContainsMouseChanged: {
                            if (containsMouse)
                                root.hoverEntry(row.entry, root.columnIndex);
                        }
                        onClicked: function(mouse) {
                            if (!row.usable)
                                return;
                            if (row.entry.hasChildren) {
                                root.hoverEntry(row.entry, root.columnIndex);
                            } else {
                                row.entry.triggered();
                                root.leafTriggered();
                            }
                        }
                    }
                }
            }
        }
    }
}

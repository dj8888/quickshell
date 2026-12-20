import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

// One workspace button: number + inline app icons (with count badges when an
// app has multiple windows) + a hover card with individual window titles.
Rectangle {
    id: root

    required property var workspace
    signal activateRequested()

    readonly property bool hovered: hoverArea.containsMouse
    readonly property bool specialActive: root.workspace
        && root.workspace.isSpecial
        && (root.workspace.active || root.workspace.focused)

    implicitWidth: content.implicitWidth + BarConfig.workspaceChipPadding * 2
    implicitHeight: BarConfig.height
    color: root.workspace.urgent
        ? Theme.urgent
        : root.specialActive
            ? Qt.rgba(Theme.yellow.r, Theme.yellow.g, Theme.yellow.b, 0.12)
            : root.workspace.focused
                ? Theme.activeWorkspaceBackground
                : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fastDuration } }

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: BarConfig.workspaceChipInnerSpacing

        Text {
            text: root.workspace.label
            color: root.specialActive ? Theme.yellow : Theme.textBright
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: root.workspace.focused || root.specialActive ? Font.Bold : Font.DemiBold
            Layout.alignment: Qt.AlignVCenter
        }

        Repeater {
            model: root.workspace.apps

            delegate: RowLayout {
                required property var modelData
                spacing: 1
                Layout.alignment: Qt.AlignVCenter

                Text {
                    text: modelData.icon
                    color: root.workspace.focused ? Theme.textBright : Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    Layout.alignment: Qt.AlignVCenter
                }

                Rectangle {
                    visible: modelData.count > 1
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: badgeLabel.implicitWidth + 6
                    implicitHeight: 12
                    radius: implicitHeight / 2
                    color: Theme.badgeBackground

                    Text {
                        id: badgeLabel
                        anchors.centerIn: parent
                        text: modelData.count
                        color: Theme.badgeForeground
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeBadge
                        font.bold: true
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.underlineHeight
        color: root.specialActive ? Theme.yellow : Theme.underline
        visible: root.workspace.focused || root.specialActive || root.hovered
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activateRequested()
    }

    PopupWindow {
        id: workspacePopup
        visible: hoverArea.containsMouse && root.workspace.apps.length > 0
        color: "transparent"
        implicitWidth: hoverCard.implicitWidth
        implicitHeight: hoverCard.implicitHeight

        anchor.item: root
        anchor.rect.x: root.width / 2 - workspacePopup.implicitWidth / 2
        anchor.rect.y: root.height + BarConfig.hoverCardGap
        anchor.adjustment: PopupAdjustment.Slide

        HoverCard {
            id: hoverCard
            anchors.fill: parent

            Text {
                text: root.workspace.isSpecial
                    ? "Scratchpad"
                    : "Workspace " + root.workspace.name
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.bold: true
            }

            Repeater {
                model: root.workspace.apps

                delegate: ColumnLayout {
                    id: appGroup
                    required property var modelData
                    spacing: 4

                    RowLayout {
                        spacing: 6

                        Text {
                            text: appGroup.modelData.icon
                            color: Theme.textBright
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: appGroup.modelData.name
                            color: Theme.textBright
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            text: appGroup.modelData.count > 1
                                ? appGroup.modelData.count + " windows"
                                : "1 window"
                            color: Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            Layout.alignment: Qt.AlignVCenter
                        }
                    }

                    Repeater {
                        model: appGroup.modelData.toplevels

                        delegate: RowLayout {
                            required property var modelData
                            spacing: 6
                            Layout.leftMargin: 18

                            Text {
                                text: WindowRules.fallbackIcon
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                text: WindowRules.cleanTitle(modelData.title || "") || "(untitled)"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                elide: Text.ElideRight
                                Layout.maximumWidth: BarConfig.hoverCardMaxWidth - 60
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }
                    }
                }
            }
        }
    }
}

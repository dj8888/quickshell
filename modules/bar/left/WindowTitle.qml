import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Curved boundary followed by the application icon and truncated window title.
// Hidden when there is no focused window.
Item {
    id: root

    readonly property var activeWindow: HyprWorkspaces.activeWindow
    readonly property bool hasWindow: activeWindow !== null && activeWindow.title !== ""

    visible: hasWindow
    implicitWidth: hasWindow ? content.implicitWidth + BarConfig.windowTitlePaddingRight : 0
    implicitHeight: BarConfig.height

    RowLayout {
        id: content
        anchors.centerIn: parent
        spacing: 0

        CurvedBoundary {
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: BarConfig.windowBoundaryHorizontalMargin
            Layout.rightMargin: BarConfig.windowBoundaryHorizontalMargin
        }

        RowLayout {
            spacing: BarConfig.windowTitleIconGap
            Layout.alignment: Qt.AlignVCenter

            Text {
                text: root.activeWindow ? root.activeWindow.icon : ""
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: root.hasWindow ? root.activeWindow.title : ""
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    PopupWindow {
        id: titlePopup
        visible: hoverArea.containsMouse && root.hasWindow
        color: "transparent"
        implicitWidth: titleCard.implicitWidth
        implicitHeight: titleCard.implicitHeight

        anchor.item: root
        anchor.rect.x: root.width / 2 - titlePopup.implicitWidth / 2
        anchor.rect.y: root.height + BarConfig.hoverCardGap
        anchor.adjustment: PopupAdjustment.Slide

        HoverCard {
            id: titleCard
            anchors.fill: parent

            RowLayout {
                spacing: 6

                Text {
                    text: root.activeWindow ? root.activeWindow.icon : ""
                    color: Theme.textBright
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    Layout.alignment: Qt.AlignVCenter
                }

                Text {
                    text: root.activeWindow ? root.activeWindow.appName : ""
                    color: Theme.textBright
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            Text {
                text: root.activeWindow ? root.activeWindow.fullTitle : ""
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                Layout.preferredWidth: Math.min(implicitWidth, BarConfig.hoverCardMaxWidth)
            }
        }
    }
}

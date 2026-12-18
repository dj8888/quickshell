import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

// One compact clickable/wheelable reading inside the right-side System pill.
Item {
    id: root

    property bool available: true
    property bool shown: true
    property string icon: ""
    property string value: ""
    property color iconColor: Theme.text
    property color valueColor: Theme.text
    property string tooltipTitle: ""
    property string tooltipBody: ""
    property bool interactive: true
    property bool highlightOnHover: true
    property bool tooltipSuppressed: false
    property bool groupStart: false
    signal clicked()
    signal wheeled(int delta)

    readonly property bool hovered: hoverArea.containsMouse
    readonly property string tooltipText: tooltipTitle.length > 0 && tooltipBody.length > 0
        ? tooltipTitle + "\n" + tooltipBody
        : (tooltipTitle.length > 0 ? tooltipTitle : tooltipBody)

    visible: available && shown
    readonly property int contentSideInset: interactive
        ? RightBarConfig.compactInteractiveSideInset
        : RightBarConfig.compactPassiveSideInset
    implicitWidth: content.implicitWidth + contentSideInset * 2
        + (groupStart ? RightBarConfig.compactSectionInset : 0)
    implicitHeight: BarConfig.height

    Rectangle {
        visible: root.groupStart
        x: 0
        anchors.top: parent.top
        anchors.topMargin: 9
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 9
        width: 1
        color: Theme.neutralBorder
    }

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 4
        anchors.bottomMargin: 4
        radius: 9
        color: root.highlightOnHover && root.hovered && root.interactive
            ? Theme.hoverBackground
            : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        x: (root.groupStart ? RightBarConfig.compactSectionInset : 0)
            + root.contentSideInset
        spacing: 3

        Text {
            visible: root.icon.length > 0
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            color: root.iconColor
            font.family: Theme.fontFamily
            font.pixelSize: RightBarConfig.compactIconSize
        }

        Text {
            visible: root.value.length > 0
            Layout.alignment: Qt.AlignVCenter
            text: root.value
            color: root.valueColor
            font.family: Theme.fontFamily
            font.pixelSize: RightBarConfig.compactTextSize
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: function(mouse) {
            if (root.interactive && mouse.button === Qt.LeftButton)
                root.clicked();
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            const delta = event.angleDelta.y;
            if (delta !== 0) {
                root.wheeled(delta);
                event.accepted = true;
            }
        }
    }

    PopupWindow {
        id: tooltipPopup
        visible: hoverArea.containsMouse && root.available && root.shown && !root.tooltipSuppressed && root.tooltipText.length > 0
        color: "transparent"
        implicitWidth: tooltipCard.implicitWidth
        implicitHeight: tooltipCard.implicitHeight
        anchor.item: root
        anchor.rect.x: root.width / 2 - tooltipPopup.implicitWidth / 2
        anchor.rect.y: root.height + BarConfig.hoverCardGap
        anchor.adjustment: PopupAdjustment.Slide

        HoverCard {
            id: tooltipCard
            anchors.fill: parent
            padding: 10

            Text {
                visible: root.tooltipTitle.length > 0
                text: root.tooltipTitle
                textFormat: Text.PlainText
                color: Theme.textBright
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                Layout.maximumWidth: 300
                Layout.preferredWidth: Math.min(implicitWidth, 300)
            }

            Text {
                visible: root.tooltipBody.length > 0
                text: root.tooltipBody
                textFormat: Text.PlainText
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                lineHeight: 1.15
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                Layout.maximumWidth: 300
                Layout.preferredWidth: Math.min(implicitWidth, 300)
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.components

// One StatusNotifierItem rendered with Quickshell's native SystemTray icon.
Item {
    id: root

    property var trayItem: null
    property bool menuOpen: false
    signal menuRequested()
    signal menuDismissed()

    readonly property bool hovered: hoverArea.containsMouse
    readonly property bool needsAttention: trayItem ? trayItem.status === Status.NeedsAttention : false
    readonly property string tooltipTitle: {
        if (!trayItem)
            return "";
        if (trayItem.tooltipTitle.length > 0)
            return trayItem.tooltipTitle;
        if (trayItem.title.length > 0)
            return trayItem.title;
        return trayItem.id;
    }
    readonly property string tooltipBody: {
        if (!trayItem)
            return "";
        let body = trayItem.tooltipDescription.length > 0
            ? trayItem.tooltipDescription
            : (trayItem.title.length > 0 && trayItem.title !== tooltipTitle ? trayItem.title : "");
        if (needsAttention)
            body = body.length > 0 ? body + "\nNeeds attention" : "Needs attention";
        return body;
    }
    readonly property string fallbackGlyph: {
        if (!trayItem)
            return "•";
        const source = trayItem.title.length > 0 ? trayItem.title : trayItem.id;
        return source.length > 0 ? source.charAt(0).toUpperCase() : "•";
    }

    implicitWidth: RightBarConfig.trayItemWidth
    implicitHeight: BarConfig.height

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 3
        anchors.bottomMargin: 3
        radius: 8
        color: root.menuOpen || root.hovered ? Theme.hoverBackground : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fastDuration; easing.type: Easing.OutCubic } }
    }

    Image {
        id: iconImage
        anchors.centerIn: parent
        width: RightBarConfig.trayIconSize
        height: RightBarConfig.trayIconSize
        source: root.trayItem ? root.trayItem.icon : ""
        sourceSize.width: RightBarConfig.trayIconSize
        sourceSize.height: RightBarConfig.trayIconSize
        fillMode: Image.PreserveAspectFit
        smooth: true
        visible: status === Image.Ready && source.toString().length > 0
    }

    Text {
        visible: !iconImage.visible
        anchors.centerIn: parent
        text: root.fallbackGlyph
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }

    Rectangle {
        visible: root.needsAttention
        width: 5
        height: 5
        radius: width / 2
        color: Theme.orange
        anchors.right: parent.right
        anchors.rightMargin: 1
        anchors.top: parent.top
        anchors.topMargin: 4
    }

    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: function(mouse) {
            if (!root.trayItem)
                return;
            if (mouse.button === Qt.LeftButton) {
                if (root.trayItem.onlyMenu && root.trayItem.hasMenu)
                    root.menuRequested();
                else
                    root.trayItem.activate();
            } else if (mouse.button === Qt.MiddleButton) {
                root.trayItem.secondaryActivate();
            } else if (mouse.button === Qt.RightButton) {
                if (root.trayItem.hasMenu)
                    root.menuRequested();
                else
                    root.trayItem.secondaryActivate();
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(event) {
            if (!root.trayItem)
                return;
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (delta === 0)
                return;
            root.trayItem.scroll(delta > 0 ? 120 : -120, event.angleDelta.x !== 0 && event.angleDelta.y === 0);
            event.accepted = true;
        }
    }

    PopupWindow {
        id: tooltipPopup
        visible: hoverArea.containsMouse && !root.menuOpen && root.tooltipTitle.length > 0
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
                font.pixelSize: 11
                lineHeight: 1.15
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                Layout.maximumWidth: 300
                Layout.preferredWidth: Math.min(implicitWidth, 300)
            }
        }
    }

    TrayMenuPopup {
        parentItem: root
        trayItem: root.trayItem
        shown: root.menuOpen
        onMenuCloseRequested: root.menuDismissed()
    }
}

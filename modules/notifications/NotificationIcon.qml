import QtQuick
import Quickshell
import qs.config
import qs.services

// Application icon for notification groups. Resolves the icon through the
// notification's appIcon/desktop entry, only displays the Image once loaded,
// and shows a meaningful fallback glyph if resolution or loading fails.
Item {
    id: root

    property var notification: null
    property int iconSize: 34
    property color ringColor: Theme.neutralBorder
    property bool ringVisible: false

    readonly property string resolvedSource: notification
        ? NotificationService.iconSource(notification) : ""
    readonly property string fallbackSource: Quickshell.iconPath("dialog-information", true)
    property bool usingFallback: false
    readonly property string currentSource: usingFallback || resolvedSource.length === 0
        ? fallbackSource : resolvedSource

    implicitWidth: iconSize
    implicitHeight: iconSize

    onResolvedSourceChanged: usingFallback = false

    Rectangle {
        anchors.fill: parent
        radius: Math.round(root.iconSize * 0.30)
        color: Theme.overlayElevated
        border.width: root.ringVisible ? 1 : 0
        border.color: root.ringVisible ? root.ringColor : Theme.cardBorder
    }

    Image {
        id: icon
        anchors.fill: parent
        anchors.margins: root.iconSize >= 32 ? 5 : 4
        source: root.currentSource
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        smooth: true
        visible: status === Image.Ready
        onStatusChanged: {
            if (status === Image.Error || status === Image.Null) {
                if (!root.usingFallback && root.resolvedSource.length > 0)
                    root.usingFallback = true;
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: icon.status === Image.Error || icon.status === Image.Null
            || (root.currentSource.length === 0)
        text: "\u{F0F3}"
        color: Theme.textSecondary
        font.family: Theme.iconFontFamily
        font.pixelSize: Math.round(root.iconSize * 0.46)
    }
}

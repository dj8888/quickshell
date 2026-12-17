import QtQuick
import QtQuick.Layouts
import qs.config

// Shared popup card surface. Wrap it in a Quickshell PopupWindow.
Rectangle {
    id: root

    default property alias content: column.data
    property int padding: BarConfig.hoverCardPadding

    implicitWidth: column.implicitWidth + padding * 2
    implicitHeight: column.implicitHeight + padding * 2
    color: Theme.cardBackground
    radius: Theme.cardRadius
    border.width: Theme.borderWidth
    border.color: Theme.cardBorder

    ColumnLayout {
        id: column
        anchors.centerIn: parent
        spacing: BarConfig.hoverCardSpacing
    }
}

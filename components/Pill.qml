import QtQuick
import QtQuick.Layouts
import qs.config

// Shared black-glass pill container. Modules declare their content as children.
Rectangle {
    id: root

    default property alias content: contentRow.data
    property alias overlayContent: overlayLayer.data
    property alias spacing: contentRow.spacing
    property int paddingLeft: 0
    property int paddingRight: 0
    property int paddingTop: 0
    property int paddingBottom: 0

    implicitWidth: contentRow.implicitWidth + paddingLeft + paddingRight
    implicitHeight: BarConfig.height
    radius: Theme.radius
    color: Theme.pillBackground
    clip: true

    RowLayout {
        id: contentRow
        anchors.fill: parent
        anchors.leftMargin: root.paddingLeft
        anchors.rightMargin: root.paddingRight
        anchors.topMargin: root.paddingTop
        anchors.bottomMargin: root.paddingBottom
        spacing: 0
    }

    Item {
        id: overlayLayer
        anchors.fill: parent
        z: 2
    }
}

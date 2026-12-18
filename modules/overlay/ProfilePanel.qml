import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.services

// Native PowerProfiles selector; no session actions are mixed into this view.
Item {
    id: root

    property real padding: 14
    property int selectedIndex: 0
    readonly property var profiles: {
        const values = [
            { value: PowerProfile.PowerSaver, title: "Power saver", subtitle: "Prioritize battery life", icon: "󰾆" },
            { value: PowerProfile.Balanced, title: "Balanced", subtitle: "Everyday performance and efficiency", icon: "󰾅" }
        ];
        if (PowerProfiles.hasPerformanceProfile)
            values.push({ value: PowerProfile.Performance, title: "Performance", subtitle: "Prioritize sustained performance", icon: "󰓅" });
        return values;
    }
    readonly property string degradation: {
        switch (PowerProfiles.degradationReason) {
        case PerformanceDegradationReason.LapDetected:
            return "Performance is limited while the laptop is undocked.";
        case PerformanceDegradationReason.HighTemperature:
            return "Performance is limited because the system is hot.";
        default:
            return "";
        }
    }
    function subtitleFor(profile) {
        if (profile.value === PowerProfile.Performance
            && PowerProfiles.profile === PowerProfile.Performance
            && root.degradation.length > 0)
            return root.degradation;
        return profile.subtitle;
    }
    function accentFor(profile) {
        switch (profile.value) {
        case PowerProfile.PowerSaver: return Theme.green;
        case PowerProfile.Balanced: return Theme.accentSecondary;
        case PowerProfile.Performance: return Theme.red;
        default: return Theme.text;
        }
    }
    function chooseProfile(profile) {
        PowerProfiles.profile = profile;
        OverlayManager.close();
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: 9

        Text {
            text: "Power profile"
            color: Theme.textBright
            font.family: Theme.uiFontFamily
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }
        Repeater {
            id: profileRows
            model: root.profiles
            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index
                readonly property bool selected: PowerProfiles.profile === modelData.value
                readonly property bool hovered: rowHover.hovered
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                activeFocusOnTab: true
                radius: 11
                color: selected ? Theme.overlaySelected : hovered ? Theme.neutralHover : "transparent"
                border.width: selected || activeFocus ? 1 : 0
                border.color: activeFocus ? Theme.textSecondary : Theme.overlayBorder
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.chooseProfile(row.modelData.value);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                        root.selectedIndex = Math.min(root.profiles.length - 1, index + 1);
                        profileRows.itemAt(root.selectedIndex).forceActiveFocus();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                        root.selectedIndex = Math.max(0, index - 1);
                        profileRows.itemAt(root.selectedIndex).forceActiveFocus();
                        event.accepted = true;
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 12
                    spacing: 10
                    Text {
                        text: row.modelData.icon
                        color: root.accentFor(row.modelData)
                        font.family: Theme.iconFontFamily
                        font.pixelSize: 19
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text {
                                text: row.modelData.title
                                color: Theme.textBright
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 13
                                font.weight: Font.Medium
                            }
                            Text {
                                visible: row.selected
                                text: "✓"
                                color: root.accentFor(row.modelData)
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                            Item { Layout.fillWidth: true }
                        }
                        Text {
                            text: root.subtitleFor(row.modelData)
                            color: Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedIndex = index;
                        root.chooseProfile(row.modelData.value);
                    }
                }
                HoverHandler {
                    id: rowHover
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }

    Component.onCompleted: Qt.callLater(function() {
        for (let i = 0; i < root.profiles.length; ++i) {
            if (root.profiles[i].value === PowerProfiles.profile) {
                root.selectedIndex = i;
                profileRows.itemAt(i).forceActiveFocus();
                break;
            }
        }
    })
}

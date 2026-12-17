import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// The waveform, network state, and clock share one continuous pill surface.
Pill {
    id: root

    paddingLeft: CenterConfig.horizontalPadding
    paddingRight: CenterConfig.horizontalPadding
    spacing: CenterConfig.sectionSpacing

    MediaSection { Layout.alignment: Qt.AlignVCenter }
    NetworkSection { Layout.alignment: Qt.AlignVCenter }
    ClockSection { Layout.alignment: Qt.AlignVCenter }
}

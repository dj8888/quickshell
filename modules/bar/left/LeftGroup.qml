import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Left group of the bar: one continuous pill containing the workspace
// buttons followed by "> active window title".
Pill {
    id: root

    paddingLeft: BarConfig.pillPaddingLeft
    paddingRight: 0
    spacing: 0

    Workspaces {
        Layout.fillHeight: true
    }

    WindowTitle {
        Layout.fillHeight: true
    }
}

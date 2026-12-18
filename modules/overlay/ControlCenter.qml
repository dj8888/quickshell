import QtQuick
import QtQuick.Layouts
import qs.config

RowLayout {
    spacing: 18
    MediaPanel {
        embedded: true
        Layout.preferredWidth: 290
        Layout.fillHeight: true
    }
    Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.overlayBorder }
    ConnectivityPanel {
        Layout.preferredWidth: 590
        Layout.fillHeight: true
    }
    Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.overlayBorder }
    CalendarPanel {
        Layout.preferredWidth: 270
        Layout.fillHeight: true
    }
}

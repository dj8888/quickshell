import QtQuick
import QtQuick.Layouts
import qs.config

RowLayout {
    spacing: 14
    MediaPanel {
        embedded: true
        Layout.preferredWidth: 290
        Layout.fillHeight: true
    }
    Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.overlayBorder }
    ConnectivityPanel {
        embedded: true
        Layout.preferredWidth: 450
        Layout.fillHeight: true
    }
    Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: Theme.overlayBorder }
    CalendarPanel {
        Layout.preferredWidth: 380
        Layout.fillHeight: true
    }
}

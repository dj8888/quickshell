pragma Singleton

import Quickshell
import QtQuick

// One owner for global overlay mode, switching and dismissal.
Singleton {
    id: root

    property string mode: "closed"
    property bool closing: false
    // Right-bar panels use their own anchored host. Opening one must not hide
    // the independent center pill or activate the center overlay surface.
    readonly property bool rightModuleMode: mode === "power"
        || mode === "battery"
        || mode === "powerProfile"

    function open(nextMode) {
        if (nextMode === "" || nextMode === "closed") {
            close();
            return;
        }
        closing = false;
        mode = nextMode;
    }

    function close() {
        if (mode === "closed" || closing)
            return;
        closing = true;
    }

    function finishClose() {
        if (!closing)
            return;
        mode = "closed";
        closing = false;
    }
}

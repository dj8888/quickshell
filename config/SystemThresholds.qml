pragma Singleton

import Quickshell
import QtQuick

// Warning thresholds, hysteresis, and sampling periods for right-bar metrics.
Singleton {
    id: root

    // CPU usage (%): amber at 75, red at 90.
    readonly property real cpuWarning: 75
    readonly property real cpuCritical: 90
    readonly property real cpuHysteresis: 3
    readonly property int cpuIntervalMs: 2000

    // RAM usage (%): amber at 80, red at 90. Used = MemTotal - MemAvailable.
    readonly property real memoryWarning: 80
    readonly property real memoryCritical: 90
    readonly property real memoryHysteresis: 2
    readonly property int memoryIntervalMs: 5000

    // CPU temperature (°C): normal below 75, amber 75-79, red >= 80.
    readonly property real temperatureWarning: 75
    readonly property real temperatureCritical: 80
    readonly property real temperatureHysteresis: 2
    readonly property int temperatureIntervalMs: 5000

    // Battery percentage: warning at 30, critical at 15.
    readonly property real batteryWarning: 30
    readonly property real batteryCritical: 15

    // Move a severity one step up/down only after crossing a threshold by the
    // configured hysteresis band, preventing flicker around boundaries.
    function nextSeverity(previous, value, warning, critical, hysteresis) {
        if (previous === "critical") {
            if (value >= critical - hysteresis)
                return "critical";
            if (value >= warning - hysteresis)
                return "warning";
            return "normal";
        }
        if (previous === "warning") {
            if (value >= critical)
                return "critical";
            if (value >= warning - hysteresis)
                return "warning";
            return "normal";
        }
        if (value >= critical)
            return "critical";
        if (value >= warning)
            return "warning";
        return "normal";
    }
}

pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import QtQuick

// Native BlueZ device state. Discovery itself is read-only in Quickshell 0.3.2.
Singleton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property bool enabled: adapter ? adapter.enabled : false
    property string discoveryError: ""

    Process {
        id: startDiscoveryCall
        stdout: StdioCollector {}
        stderr: StdioCollector { onStreamFinished: if (this.text.trim().length) BluetoothService.discoveryError = this.text.trim() }
    }
    Process { id: stopDiscoveryCall }
    Timer {
        id: discoveryTimeout
        interval: 12000
        onTriggered: BluetoothService.stopDiscovery()
    }

    function knownDevices() { return devices.filter(device => device.paired || device.bonded); }
    function discoveredDevices() { return devices.filter(device => !device.paired && !device.bonded); }
    function toggleEnabled() { if (adapter) adapter.enabled = !adapter.enabled; }
    function startDiscovery() {
        if (!adapter || !adapter.enabled || adapter.discovering) return;
        discoveryError = "";
        // Quickshell 0.3.2 exposes BlueZ devices reactively but only reports
        // discovery state; busctl makes the one-shot BlueZ start/stop request.
        startDiscoveryCall.command = ["busctl", "call", "org.bluez", adapter.dbusPath, "org.bluez.Adapter1", "StartDiscovery"];
        startDiscoveryCall.running = true;
        discoveryTimeout.restart();
    }
    function stopDiscovery() {
        if (!adapter || !adapter.discovering) return;
        stopDiscoveryCall.command = ["busctl", "call", "org.bluez", adapter.dbusPath, "org.bluez.Adapter1", "StopDiscovery"];
        stopDiscoveryCall.running = true;
    }
}

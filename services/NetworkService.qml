pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Networking
import qs.config

// Reactive NetworkManager state plus Linux route/sysfs metadata for choosing
// the active device and identifying RNDIS phone tethering.
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property var wifiDevice: findWifiDevice()
    readonly property var wiredDevice: findWiredDevice()
    readonly property string routeInterface: parseDefaultRoute(route4.text, route6.text)
    readonly property var activeDevice: findActiveDevice()
    // Read signal only from the AP that NetworkManager marks connected on
    // the selected active Wi-Fi device. Never use a stronger scanned AP.
    readonly property var connectedWifi: findConnectedWifi(root.activeDevice)
    readonly property string kind: findKind()
    readonly property string icon: findIcon()
    readonly property color iconColor: {
        if (root.kind === "wifi")
            return root.signalStrength >= 50 ? Theme.green : Theme.yellow;
        if (root.kind === "wired" || root.kind === "usb")
            return Theme.green;
        if (root.kind === "disconnected")
            return Theme.red;
        return Theme.text;
    }
    // Quickshell exposes WifiNetwork.signalStrength as 0.0–1.0, while
    // NetworkManager's UI/diagnostics show the equivalent 0–100 percentage.
    readonly property real signalStrength: connectedWifi
        ? connectedWifi.signalStrength * 100
        : 0
    readonly property int signalLevel: wifiSignalLevel(signalStrength)
    readonly property string interfaceName: activeDevice ? activeDevice.name : ""
    readonly property string connectedSsid: connectedWifi ? connectedWifi.name : ""
    readonly property string diagnostics: "if=" + interfaceName
        + " ssid=" + connectedSsid
        + " signal=" + Math.round(signalStrength) + "% level=" + signalLevel
    readonly property bool hidden: !activeDevice && !Networking.wifiEnabled

    FileView {
        id: route4
        path: "/proc/net/route"
        watchChanges: true
    }

    FileView {
        id: route6
        path: "/proc/net/ipv6_route"
        watchChanges: true
    }

    FileView {
        id: wiredUevent
        path: root.wiredDevice
            ? "/sys/class/net/" + root.wiredDevice.name + "/device/uevent"
            : "/proc/self/cmdline"
        watchChanges: true
    }

    Component.onCompleted: logDiagnostics()
    onActiveDeviceChanged: logDiagnostics()
    onConnectedWifiChanged: logDiagnostics()
    onSignalStrengthChanged: logDiagnostics()

    function findWifiDevice() {
        // Prefer an associated adapter when more than one Wi-Fi device exists.
        for (const device of root.devices) {
            if (device.type === DeviceType.Wifi && device.connected)
                return device;
        }
        for (const device of root.devices) {
            if (device.type === DeviceType.Wifi)
                return device;
        }
        return null;
    }

    function findConnectedWifi(device) {
        if (!device)
            return null;
        for (const network of device.networks.values) {
            if (network.connected && network.device === device)
                return network;
        }
        return null;
    }

    function findWiredDevice() {
        for (const device of root.devices) {
            if (device.type === DeviceType.Wired)
                return device;
        }
        return null;
    }

    function parseDefaultRoute(ipv4Text, ipv6Text) {
        let candidates = [];

        for (const line of String(ipv4Text || "").split("\n").slice(1)) {
            const fields = line.trim().split(/\s+/);
            if (fields.length < 8 || fields[1] !== "00000000" || fields[7] !== "00000000")
                continue;
            if ((parseInt(fields[3], 16) & 1) === 0)
                continue;
            candidates.push({ name: fields[0], metric: Number(fields[6]) || 0 });
        }

        // Prefer the lowest-metric IPv4 default route as the compact
        // indicator's representative route. Use IPv6 only when IPv4 has none;
        // route metrics are only compared within their own address family.
        candidates.sort((a, b) => a.metric - b.metric);
        if (candidates.length)
            return candidates[0].name;

        for (const line of String(ipv6Text || "").split("\n")) {
            const fields = line.trim().split(/\s+/);
            if (fields.length < 10 || fields[0] !== "00000000000000000000000000000000" || fields[1] !== "00")
                continue;
            if ((parseInt(fields[8], 16) & 1) === 0)
                continue;
            candidates.push({ name: fields[9], metric: parseInt(fields[5], 16) || 0 });
        }

        candidates.sort((a, b) => a.metric - b.metric);
        return candidates.length ? candidates[0].name : "";
    }

    function findActiveDevice() {
        if (root.routeInterface) {
            for (const device of root.devices) {
                if (device.name === root.routeInterface && device.connected)
                    return device;
            }
        }

        // NetworkManager's QML API does not expose default-route metrics. The
        // watched route files provide a change-triggered fallback; when no
        // default route is available, prefer connected Wi-Fi, then wired.
        if (root.wifiDevice && root.wifiDevice.connected)
            return root.wifiDevice;
        if (root.wiredDevice && root.wiredDevice.connected)
            return root.wiredDevice;
        return null;
    }

    function findKind() {
        if (!root.activeDevice)
            return Networking.wifiEnabled ? "disconnected" : "hidden";
        if (root.activeDevice.type === DeviceType.Wifi)
            return "wifi";
        if (/^DRIVER=rndis_host$/m.test(wiredUevent.text || ""))
            return "usb";
        return "wired";
    }

    function findIcon() {
        if (root.kind === "wifi") {
            // Five visual levels. The first four are the installed Nerd Font
            // Wi-Fi strength glyphs; the standard full Wi-Fi glyph marks level 5.
            if (root.signalStrength >= 80) return "󰖩";
            if (root.signalStrength >= 60) return "󰤨";
            if (root.signalStrength >= 40) return "󰤥";
            if (root.signalStrength >= 20) return "󰤢";
            return "󰤟";
        }
        if (root.kind === "usb") return "󰌗";
        if (root.kind === "wired") return "󰈀";
        if (root.kind === "disconnected") return "󰤭";
        return "";
    }

    function wifiSignalLevel(signal) {
        if (signal >= 80) return 5;
        if (signal >= 60) return 4;
        if (signal >= 40) return 3;
        if (signal >= 20) return 2;
        return 1;
    }

    // Temporary validation output: current device, associated SSID, raw NM
    // signal percentage, and the compact icon level selected from that value.
    function logDiagnostics() {
        console.info("[NetworkService] " + root.diagnostics);
    }
}

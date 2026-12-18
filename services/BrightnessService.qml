pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs.config

// Event-driven display backlight state and user adjustments.
//
// Discovery runs once. Reading/watching uses FileView on the discovered sysfs
// device; visible changes are delivered by inotify. Adjustment uses the
// session's logind D-Bus SetBrightness method, with one-shot brightnessctl as
// a fallback only when logind rejects the request.
Singleton {
    id: root

    property string deviceName: ""
    property string devicePath: ""
    property bool discovered: false
    property string lastAdjustError: ""

    readonly property bool available: discovered && deviceName.length > 0 && devicePath.length > 0
    readonly property real rawBrightness: parseNumber(brightnessFile.text())
    readonly property real maxBrightness: parseNumber(maxBrightnessFile.text())
    readonly property bool supported: available && maxBrightness > 0
    readonly property real level: supported ? clamp01(rawBrightness / maxBrightness) : 0
    readonly property int percent: Math.round(level * 100)
    readonly property string sessionPath: sessionPathFor(Quickshell.env("XDG_SESSION_ID"))

    FileView {
        id: brightnessFile
        path: root.devicePath.length > 0 ? root.devicePath + "/brightness" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    FileView {
        id: maxBrightnessFile
        path: root.devicePath.length > 0 ? root.devicePath + "/max_brightness" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    // Dynamic discovery excludes keyboard/indicator LEDs and prefers the
    // Intel panel device when several backlights exist.
    Process {
        id: discovery
        command: ["sh", "-c",
            "for d in /sys/class/backlight/*; do " +
            "[ -d \"$d\" ] || continue; " +
            "n=${d##*/}; " +
            "case \"$n\" in *kbd*|*keyboard*|*led*) continue;; esac; " +
            "[ -r \"$d/brightness\" ] && [ -r \"$d/max_brightness\" ] || continue; " +
            "p=10; " +
            "[ \"$n\" = \"intel_backlight\" ] && p=100; " +
            "case \"$n\" in *intel*) p=$((p+40));; esac; " +
            "printf '%03d %s\\n' \"$p\" \"$d\"; " +
            "done | sort -nr | cut -d' ' -f2-"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.applyDiscovery(this.text)
        }
    }

    // Logind is the primary adjustment path for an active local session.
    Process {
        id: setBrightnessCall
        property int requestedRaw: 0
        property string requestedDevice: ""
        stdout: StdioCollector {}
        stderr: StdioCollector { id: setBrightnessErr }
        onExited: function(exitCode, exitStatus) {
            if (exitCode === 0) {
                root.lastAdjustError = "";
                return;
            }
            root.lastAdjustError = setBrightnessErr.text.trim();
            // One-shot fallback only for an explicit user adjustment action.
            Quickshell.execDetached(["brightnessctl", "-q", "-d", requestedDevice, "set", String(requestedRaw)]);
        }
    }

    Component.onCompleted: {
        if (!discovery.running && !root.discovered)
            discovery.running = true;
    }

    function parseNumber(value) {
        const parsed = Number(String(value || "").trim());
        return Number.isFinite(parsed) && parsed >= 0 ? parsed : 0;
    }
    function clamp01(value) {
        return Math.max(0, Math.min(1, Number(value) || 0));
    }
    function sessionPathFor(id) {
        const session = String(id || "").trim();
        return session.length > 0 ? "/org/freedesktop/login1/session/" + session : "";
    }
    function applyDiscovery(text) {
        const lines = String(text || "").split("\n");
        for (const line of lines) {
            const candidate = line.trim();
            if (!candidate.startsWith("/sys/class/backlight/"))
                continue;
            const name = candidate.slice(candidate.lastIndexOf("/") + 1);
            if (!name.length || /kbd|keyboard|led/i.test(name))
                continue;
            devicePath = candidate;
            deviceName = name;
            discovered = true;
            return;
        }
        devicePath = "";
        deviceName = "";
        discovered = true;
    }
    function refresh() {
        if (!discovery.running)
            discovery.running = true;
    }
    // Adjust by a normalized delta (for example +0.05 for 5%).
    function adjust(delta) {
        if (!supported)
            return;
        const next = clamp01(level + Number(delta || 0));
        const raw = Math.max(0, Math.min(Math.round(maxBrightness), Math.round(next * maxBrightness)));
        setRaw(raw);
    }
    function setRaw(raw) {
        if (!supported)
            return;
        const target = Math.max(0, Math.min(Math.round(maxBrightness), Math.round(Number(raw) || 0)));
        if (sessionPath.length === 0) {
            fallbackSet(target);
            return;
        }
        setBrightnessCall.requestedRaw = target;
        setBrightnessCall.requestedDevice = deviceName;
        setBrightnessCall.command = [
            "busctl", "--system", "call",
            "org.freedesktop.login1", sessionPath,
            "org.freedesktop.login1.Session", "SetBrightness",
            "ssu", "backlight", deviceName, String(target)
        ];
        if (!setBrightnessCall.running)
            setBrightnessCall.running = true;
    }
    function fallbackSet(raw) {
        Quickshell.execDetached(["brightnessctl", "-q", "-d", deviceName, "set", String(raw)]);
    }
}

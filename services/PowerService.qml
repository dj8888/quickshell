pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config
import qs.services

// Native UPower battery state plus narrowly scoped session and charge-limit
// actions. All privileged operations go through logind or UPower D-Bus;
// nothing here writes sysfs or invokes sudo/pkexec.
Singleton {
    id: root

    // --- Battery / UPower -------------------------------------------------
    readonly property var upowerDevices: UPower.devices.values
    readonly property var batteryDevices: upowerDevices.filter(device =>
        device.type === UPowerDeviceType.Battery && device.isPresent
    )
    readonly property var laptopBattery: {
        for (const device of batteryDevices) {
            if (device.isLaptopBattery)
                return device;
        }
        return batteryDevices.length > 0 ? batteryDevices[0] : null;
    }
    // UPower's DisplayDevice is the aggregate source when several batteries
    // are present. A single laptop battery is used directly so its specific
    // state (for example PendingCharge) is preserved.
    readonly property var displayDevice: UPower.displayDevice
    readonly property var battery: {
        if (batteryDevices.length === 1)
            return laptopBattery;
        if (displayDevice && displayDevice.type === UPowerDeviceType.Battery && displayDevice.isPresent)
            return displayDevice;
        return laptopBattery;
    }
    readonly property bool hasBattery: battery !== null && battery.isPresent
        && battery.type === UPowerDeviceType.Battery
    // Quickshell's UPower binding exposes Percentage in 0..1 (it converts
    // the D-Bus 0..100 value by *0.01), so scale back to percent for display.
    readonly property real percentage: hasBattery
        ? Math.max(0, Math.min(100, (Number(battery.percentage) || 0) * 100))
        : 0
    readonly property int roundedPercentage: Math.round(percentage)
    readonly property int batteryState: hasBattery ? battery.state : UPowerDeviceState.Unknown
    readonly property bool charging: batteryState === UPowerDeviceState.Charging
    readonly property bool pendingCharge: batteryState === UPowerDeviceState.PendingCharge
    readonly property bool pendingDischarge: batteryState === UPowerDeviceState.PendingDischarge
    readonly property bool fullyCharged: batteryState === UPowerDeviceState.FullyCharged
    readonly property bool plugged: !UPower.onBattery || charging || pendingCharge || fullyCharged
        || batteryState === UPowerDeviceState.Empty
    readonly property string batterySeverity: {
        if (!hasBattery)
            return "normal";
        if (percentage <= SystemThresholds.batteryCritical)
            return "critical";
        if (percentage <= SystemThresholds.batteryWarning)
            return "warning";
        return plugged ? "good" : "normal";
    }
    readonly property color batteryColor: batterySeverity === "critical"
        ? Theme.red
        : batterySeverity === "warning"
            ? Theme.yellow
            : batterySeverity === "good"
                ? Theme.green
                : Theme.text
    readonly property string batteryStateText: stateLabel(batteryState)
    readonly property string batteryModel: hasBattery && battery.model.length > 0
        ? battery.model
        : "Battery"
    readonly property string batteryIcon: iconForPercentage(percentage)
    readonly property bool onBattery: UPower.onBattery

    // --- Bluetooth headset identity / optional UPower battery -------------
    // Match generically from the active PipeWire sink and UPower audio device
    // metadata. Never match by a device-specific name.
    readonly property var headsetDevices: upowerDevices.filter(device =>
        device.isPresent && (device.type === UPowerDeviceType.Headset
            || device.type === UPowerDeviceType.Headphones
            || device.type === UPowerDeviceType.BluetoothGeneric)
    )
    readonly property var headsetDevice: resolveHeadsetDevice()
    readonly property string headsetIdentity: AudioService.outputIsBluetooth
        ? AudioService.outputName
        : ""
    readonly property bool bluetoothHeadsetActive: AudioService.outputIsBluetooth
    readonly property bool headsetBatteryAvailable: headsetDevice !== null
        && Number(headsetDevice.percentage) > 0
    readonly property int headsetBatteryPercent: headsetBatteryAvailable
        ? Math.round(Math.max(0, Math.min(100, (Number(headsetDevice.percentage) || 0) * 100)))
        : -1

    // --- Session capabilities / actions ----------------------------------
    property bool canSuspend: false
    property bool canReboot: false
    property bool canPowerOff: false
    property bool capabilitiesReady: false
    property real sessionStartedAtMs: 0
    property real sessionClockMs: Date.now()
    property string pendingAction: ""
    property string actionError: ""
    property bool powerProfilesAvailable: false
    property int powerProfilesProbeAttempts: 0
    readonly property var sessionActions: buildSessionActions()
    readonly property var pendingActionDetails: actionDetails(pendingAction)
    readonly property string sessionDuration: formatSessionDuration()

    // --- Charge threshold state ------------------------------------------
    property string batteryObjectPath: ""
    property bool thresholdSupported: false
    property bool thresholdEnabled: false
    property int thresholdStartDb: 0
    property int thresholdEndDb: 0
    property int thresholdSettingsSupported: 0
    property string thresholdError: ""
    property string thresholdToggleError: ""
    property bool thresholdToggling: false
    property bool thresholdQueryRunning: false
    property int requestedThresholdEnabled: 0

    readonly property string batteryNativePath: laptopBattery ? laptopBattery.nativePath : ""
    readonly property string batterySysfsDir: batteryNativePath.length > 0
        ? "/sys/class/power_supply/" + batteryNativePath
        : ""
    readonly property int sysfsStartThreshold: parsePositiveInt(thresholdStartFile.text())
    readonly property int sysfsEndThreshold: parsePositiveInt(thresholdEndFile.text())
    // Prefer UPower's read-only threshold properties: they expose the
    // preconfigured start/end values (BAT0: 75/80) and remain stable while
    // EnableChargeThreshold(false) temporarily parks the sysfs values at 0/100.
    readonly property int thresholdStart: thresholdStartDb > 0
        ? thresholdStartDb
        : sysfsStartThreshold
    readonly property int thresholdEnd: thresholdEndDb > 0
        ? thresholdEndDb
        : sysfsEndThreshold

    FileView {
        id: thresholdStartFile
        path: root.batterySysfsDir.length > 0
            ? root.batterySysfsDir + "/charge_control_start_threshold"
            : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    FileView {
        id: thresholdEndFile
        path: root.batterySysfsDir.length > 0
            ? root.batterySysfsDir + "/charge_control_end_threshold"
            : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    Process {
        id: batteryPathDiscovery
        command: ["busctl", "--system", "call", "org.freedesktop.UPower",
            "/org/freedesktop/UPower", "org.freedesktop.UPower", "EnumerateDevices"]
        stdout: StdioCollector {
            onStreamFinished: root.applyBatteryObjectPath(this.text)
        }
        stderr: StdioCollector {}
    }

    Process {
        id: thresholdQuery
        stdout: StdioCollector {
            onStreamFinished: root.applyThresholdQuery(this.text)
        }
        stderr: StdioCollector { id: thresholdQueryErr }
        onExited: function(exitCode, exitStatus) {
            root.thresholdQueryRunning = false;
            if (exitCode !== 0) {
                root.thresholdError = thresholdQueryErr.text.trim();
            } else {
                root.thresholdError = "";
            }
        }
    }

    Process {
        id: thresholdToggle
        stdout: StdioCollector {}
        stderr: StdioCollector { id: thresholdToggleErr }
        onExited: function(exitCode, exitStatus) {
            root.thresholdToggling = false;
            if (exitCode === 0) {
                root.thresholdToggleError = "";
                root.thresholdEnabled = root.requestedThresholdEnabled !== 0;
                thresholdRefreshTimer.restart();
            } else {
                root.thresholdToggleError = thresholdToggleErr.text.trim();
                if (root.thresholdToggleError.length === 0)
                    root.thresholdToggleError = "UPower rejected EnableChargeThreshold";
            }
        }
    }
    Timer {
        id: thresholdRefreshTimer
        interval: 180
        onTriggered: root.refreshChargeThresholds()
    }

    // Power-profiles-daemon is exposed natively through PowerProfiles in
    // Quickshell. This one-shot probe only records whether the service is
    // currently present; it is not a recurring poll.
    Process {
        id: powerProfilesProbe
        command: ["busctl", "--system", "--no-pager", "status", "org.freedesktop.UPower.PowerProfiles"]
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: function(exitCode, exitStatus) {
            root.powerProfilesProbeAttempts += 1;
            if (exitCode === 0) {
                root.powerProfilesAvailable = true;
            } else if (root.powerProfilesProbeAttempts < 3) {
                powerProfilesRetry.restart();
            } else {
                root.powerProfilesAvailable = false;
            }
        }
    }
    Timer {
        id: powerProfilesRetry
        interval: 400
        repeat: false
        onTriggered: {
            if (!powerProfilesProbe.running)
                powerProfilesProbe.running = true;
        }
    }

    Process {
        id: capabilitiesProcess
        command: ["sh", "-c",
            "for m in CanSuspend CanHibernate CanReboot CanPowerOff; do " +
            "printf '%s=' \"$m\"; " +
            "busctl --system call org.freedesktop.login1 /org/freedesktop/login1 " +
            "org.freedesktop.login1.Manager \"$m\"; " +
            "printf '\\n'; done"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.applyCapabilities(this.text)
        }
    }

    // Read the active logind session's creation timestamp once. The value is
    // in microseconds since the Unix epoch; UI time advances locally.
    Process {
        id: sessionStartProbe
        command: ["busctl", "--system", "get-property", "org.freedesktop.login1",
            BrightnessService.sessionPath, "org.freedesktop.login1.Session", "Timestamp"]
        stdout: StdioCollector {
            onStreamFinished: root.applySessionTimestamp(this.text)
        }
        stderr: StdioCollector {}
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.sessionClockMs = Date.now()
    }

    Process {
        id: logindAction
        stdout: StdioCollector {}
        stderr: StdioCollector { id: logindActionErr }
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0) {
                const error = logindActionErr.text.trim();
                root.actionError = error.length > 0 ? error : "logind action failed";
            } else {
                root.actionError = "";
                if (root.isRightPanelMode(OverlayManager.mode) && !OverlayManager.closing)
                    OverlayManager.close();
            }
        }
    }

    Timer {
        id: suspendLockTimer
        interval: 200
        onTriggered: root.callLogind("Suspend", false)
    }

    Connections {
        target: OverlayManager
        function onModeChanged() {
            if ((OverlayManager.mode === "power" || OverlayManager.mode === "battery")
                && !OverlayManager.closing) {
                if (OverlayManager.mode === "power")
                    root.refreshSessionCapabilities();
                if (OverlayManager.mode === "battery")
                    root.refreshChargeThresholds();
            }
            if (OverlayManager.mode !== "power") {
                root.pendingAction = "";
                root.actionError = "";
            }
        }
        function onClosingChanged() {
            if (OverlayManager.closing)
                root.pendingAction = "";
        }
    }

    onBatteryNativePathChanged: {
        if (batteryNativePath.length > 0)
            discoverBatteryObjectPath();
    }

    Component.onCompleted: {
        powerProfilesProbe.running = true;
        refreshSessionCapabilities();
        discoverBatteryObjectPath();
        if (BrightnessService.sessionPath.length > 0)
            sessionStartProbe.running = true;
    }

    // --- Bluetooth headset matching ---------------------------------------
    function normalizeIdentity(value) {
        return String(value || "").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();
    }
    function isRightPanelMode(mode) {
        return mode === "power" || mode === "battery" || mode === "powerProfile";
    }
    function resolveHeadsetDevice() {
        if (!AudioService.outputIsBluetooth || headsetDevices.length === 0)
            return null;
        const sink = AudioService.sink;
        const sinkText = normalizeIdentity([
            AudioService.outputName,
            sink ? sink.name : "",
            sink ? sink.description : "",
            sink ? sink.nickname : ""
        ].join(" "));
        let best = null;
        let bestScore = -1;
        for (const device of headsetDevices) {
            const identityParts = [device.model, device.nativePath]
                .map(normalizeIdentity)
                .filter(part => part.length > 0);
            let score = 0;
            for (const part of identityParts) {
                if (part.length >= 3 && sinkText.indexOf(part) !== -1)
                    score += 5;
                for (const token of part.split(/\s+/)) {
                    if (token.length >= 3 && sinkText.indexOf(token) !== -1)
                        score += 1;
                }
            }
            if (Number(device.percentage) > 0)
                score += 0.25;
            if (score > bestScore) {
                bestScore = score;
                best = device;
            }
        }
        return best;
    }

    // --- Battery formatting ----------------------------------------------
    function parsePositiveInt(value) {
        const parsed = parseInt(String(value || "").trim(), 10);
        return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
    }
    function applySessionTimestamp(output) {
        const match = String(output || "").match(/\bt\s+(\d+)/);
        const timestampUs = match ? Number(match[1]) : 0;
        if (Number.isFinite(timestampUs) && timestampUs > 0) {
            sessionStartedAtMs = timestampUs / 1000;
            sessionClockMs = Date.now();
        }
    }
    function formatSessionDuration() {
        if (sessionStartedAtMs <= 0)
            return "";
        const minutes = Math.max(0, Math.floor((sessionClockMs - sessionStartedAtMs) / 60000));
        const days = Math.floor(minutes / 1440);
        const hours = Math.floor((minutes % 1440) / 60);
        const remainder = minutes % 60;
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + remainder + "m";
        return remainder + "m";
    }
    function stateLabel(state) {
        switch (state) {
        case UPowerDeviceState.Charging: return "Charging";
        case UPowerDeviceState.Discharging: return "Discharging";
        case UPowerDeviceState.Empty: return "Empty";
        case UPowerDeviceState.FullyCharged: return "Fully charged";
        case UPowerDeviceState.PendingCharge: return "Pending charge";
        case UPowerDeviceState.PendingDischarge: return "Pending discharge";
        default: return "Unknown";
        }
    }
    function iconForPercentage(value) {
        if (value >= 90) return "󰁹";
        if (value >= 70) return "󰂁";
        if (value >= 45) return "󰁿";
        if (value >= 20) return "󰁼";
        return "󰁺";
    }
    function batterySummary() {
        if (!hasBattery)
            return "No battery detected";
        const parts = [roundedPercentage + "%", batteryStateText];
        parts.push(plugged ? "plugged in" : "on battery");
        return parts.join(" · ");
    }
    function batteryDetails() {
        if (!hasBattery)
            return "UPower reports no present laptop battery.";
        const lines = [];
        lines.push(batteryModel + " (" + batteryStateText + ")");
        if (pendingCharge)
            lines.push("Not actively charging — plugged in, charge limit or charger pending. Not a failure.");
        else if (charging)
            lines.push("Actively charging.");
        else if (fullyCharged)
            lines.push("Fully charged.");
        else if (pendingDischarge)
            lines.push("Not actively discharging — waiting for a discharge threshold.");
        if (battery.healthSupported)
            lines.push("Health: " + Math.round(battery.healthPercentage) + "%");
        return lines.join("\n");
    }

    // --- Session actions --------------------------------------------------
    function refreshSessionCapabilities() {
        if (!capabilitiesProcess.running)
            capabilitiesProcess.running = true;
    }
    function applyCapabilities(text) {
        for (const rawLine of String(text || "").split("\n")) {
            const line = rawLine.trim();
            const match = line.match(/^Can(\w+)=(?:s\s+)?"([^"]+)"/);
            if (!match)
                continue;
            const available = match[2] === "yes";
            if (match[1] === "Suspend")
                canSuspend = available;
            else if (match[1] === "Reboot")
                canReboot = available;
            else if (match[1] === "PowerOff")
                canPowerOff = available;
        }
        capabilitiesReady = true;
    }
    function buildSessionActions() {
        const actions = [
            {
                id: "lock",
                label: "Lock",
                icon: "󰌾",
                destructive: false,
                description: "Lock this session."
            },
            {
                id: "logout",
                label: "Logout",
                icon: "󰍃",
                destructive: true,
                description: "Close applications and exit this Hyprland session."
            }
        ];
        if (canSuspend) {
            actions.push({
                id: "suspend",
                label: "Suspend",
                icon: "󰒲",
                destructive: true,
                description: "Lock the session, then suspend using logind."
            });
        }
        if (canReboot) {
            actions.push({
                id: "reboot",
                label: "Restart",
                icon: "󰜉",
                destructive: true,
                description: "Restart the computer using logind."
            });
        }
        if (canPowerOff) {
            actions.push({
                id: "poweroff",
                label: "Power Off",
                icon: "󰐥",
                destructive: true,
                description: "Power off the computer using logind."
            });
        }
        return actions;
    }
    function actionDetails(id) {
        for (const action of sessionActions) {
            if (action.id === id)
                return action;
        }
        return null;
    }
    function requestAction(id) {
        actionError = "";
        if (id === "lock" || id === "suspend") {
            pendingAction = "";
            if (id === "lock") runLock();
            else runSuspend();
            if (isRightPanelMode(OverlayManager.mode))
                OverlayManager.close();
            return;
        }
        if (actionDetails(id) !== null)
            pendingAction = id;
    }
    function confirmPending() {
        const id = pendingAction;
        pendingAction = "";
        if (id.length > 0)
            executeAction(id);
    }
    function cancelPending() {
        pendingAction = "";
    }
    function executeAction(id) {
        switch (id) {
        case "lock": runLock(); break;
        case "logout": runLogout(); break;
        case "suspend": runSuspend(); break;
        case "reboot": if (canReboot) callLogind("Reboot", false); break;
        case "poweroff": if (canPowerOff) callLogind("PowerOff", false); break;
        }
    }
    function runLock() {
        actionError = "";
        // Use the same logind session-lock request as manual and idle locks.
        // Hypridle's lock_cmd remains the compatibility fallback until the
        // Quickshell secure-lock flow passes interactive authentication tests.
        Quickshell.execDetached(["loginctl", "lock-session"]);
    }
    function runLogout() {
        actionError = "";
        // Exact exit action used by the existing Wlogout configuration:
        // hyprctl dispatch 'hl.dsp.exit()'. Hyprland's dispatch wrapper
        // evaluates the argument as a Lua dispatch call, so this must remain
        // one argument; do not pass "exit" or a bare helper name instead.
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
        if (isRightPanelMode(OverlayManager.mode))
            OverlayManager.close();
    }
    function runSuspend() {
        actionError = "";
        // Request the session lock through logind before asking logind to
        // suspend. Hypridle's sleep inhibitor waits for the lock notification.
        Quickshell.execDetached(["loginctl", "lock-session"]);
        suspendLockTimer.restart();
    }
    function callLogind(method, arg) {
        logindAction.command = [
            "busctl", "--system", "call",
            "org.freedesktop.login1", "/org/freedesktop/login1",
            "org.freedesktop.login1.Manager", method, "b", arg ? "true" : "false"
        ];
        if (!logindAction.running)
            logindAction.running = true;
    }

    // --- Charge thresholds ------------------------------------------------
    function discoverBatteryObjectPath() {
        if (batteryPathDiscovery.running)
            return;
        batteryPathDiscovery.running = true;
    }
    function applyBatteryObjectPath(output) {
        const matches = String(output || "").match(/\/org\/freedesktop\/UPower\/devices\/battery_[A-Za-z0-9_]+/g);
        if (!matches || matches.length === 0) {
            batteryObjectPath = "";
            thresholdSupported = false;
            return;
        }
        const native = String(batteryNativePath || "").replace(/[^A-Za-z0-9_]/g, "_");
        let selected = matches[0];
        if (native.length > 0) {
            for (const path of matches) {
                if (path.endsWith("battery_" + native)) {
                    selected = path;
                    break;
                }
            }
        }
        batteryObjectPath = selected;
        refreshChargeThresholds();
    }
    function refreshChargeThresholds() {
        if (batteryObjectPath.length === 0 || thresholdQuery.running)
            return;
        thresholdQuery.command = [
            "busctl", "--system", "get-property",
            "org.freedesktop.UPower", batteryObjectPath,
            "org.freedesktop.UPower.Device",
            "ChargeThresholdSupported", "ChargeThresholdEnabled",
            "ChargeStartThreshold", "ChargeEndThreshold",
            "ChargeThresholdSettingsSupported"
        ];
        thresholdQueryRunning = true;
        thresholdQuery.running = true;
    }
    function applyThresholdQuery(output) {
        const lines = String(output || "").split("\n").map(line => line.trim()).filter(line => line.length > 0);
        if (lines.length < 5)
            return;
        const supported = parseBoolLine(lines[0]);
        const enabled = parseBoolLine(lines[1]);
        const start = parseUintLine(lines[2]);
        const end = parseUintLine(lines[3]);
        const settings = parseUintLine(lines[4]);
        thresholdSupported = supported;
        thresholdEnabled = enabled;
        thresholdStartDb = start;
        thresholdEndDb = end;
        thresholdSettingsSupported = settings;
    }
    function parseBoolLine(line) {
        return /\btrue\b/.test(String(line || "")) || /\bb\s+1\b/.test(String(line || ""));
    }
    function parseUintLine(line) {
        const match = String(line || "").match(/\bu\s+(\d+)/);
        return match ? parseInt(match[1], 10) : 0;
    }
    // UPower's EnableChargeThreshold only turns the preconfigured threshold
    // values on/off. It does not accept custom start/end values; those remain
    // read-only in the UI and are never written to sysfs from this process.
    function setThresholdEnabled(enabled) {
        if (!thresholdSupported || batteryObjectPath.length === 0 || thresholdToggle.running)
            return;
        thresholdToggleError = "";
        requestedThresholdEnabled = enabled ? 1 : 0;
        thresholdToggling = true;
        thresholdToggle.command = [
            "busctl", "--system", "call",
            "org.freedesktop.UPower", batteryObjectPath,
            "org.freedesktop.UPower.Device", "EnableChargeThreshold",
            "b", enabled ? "true" : "false"
        ];
        thresholdToggle.running = true;
    }
}

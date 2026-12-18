pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import qs.config

// Single owner for the kernel-metric polling timers used by the System pill:
// /proc/stat every 2 s, /proc/meminfo every 5 s, and CPU temperature every 5 s.
Singleton {
    id: root

    property real cpuPercent: 0
    property bool cpuReady: false
    property string cpuSeverity: "normal"
    property var cpuPrevious: null

    property real memoryTotalKb: 0
    property real memoryAvailableKb: 0
    property real memoryUsedKb: 0
    property real memoryPercent: 0
    property string memorySeverity: "normal"
    readonly property real memoryUsedGiB: memoryUsedKb / 1048576
    readonly property real memoryTotalGiB: memoryTotalKb / 1048576
    readonly property real memoryAvailableGiB: memoryAvailableKb / 1048576

    property var tempCandidates: []
    property int tempIndex: 0
    property string tempPath: ""
    property string tempSource: ""
    property string tempLabel: ""
    property real tempCelsius: 0
    property bool tempSupported: false
    property string tempSeverity: "normal"
    property bool tempDiscoveryRunning: false

    property string monitorTool: ""

    readonly property string tempDisplaySource: tempSource.length > 0
        ? (tempLabel.length > 0 ? tempSource + " · " + tempLabel : tempSource)
        : ""

    FileView {
        id: cpuFile
        path: "/proc/stat"
        preload: true
        printErrors: false
        onTextChanged: root.parseCpu(cpuFile.text())
    }
    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        preload: true
        printErrors: false
        onTextChanged: root.parseMemory(memoryFile.text())
    }
    FileView {
        id: tempFile
        path: root.tempPath
        preload: true
        printErrors: false
        onTextChanged: root.parseTemperature(tempFile.text())
        onLoadFailed: root.advanceTemperatureCandidate()
    }

    Timer {
        interval: SystemThresholds.cpuIntervalMs
        running: true
        repeat: true
        onTriggered: cpuFile.reload()
    }
    Timer {
        interval: SystemThresholds.memoryIntervalMs
        running: true
        repeat: true
        onTriggered: memoryFile.reload()
    }
    Timer {
        interval: SystemThresholds.temperatureIntervalMs
        running: true
        repeat: true
        onTriggered: {
            if (root.tempSupported)
                tempFile.reload();
        }
    }

    // One-shot discovery of stable hwmon/thermal-zone CPU temperature sensors.
    Process {
        id: tempDiscovery
        command: ["sh", "-c",
            "(for h in /sys/class/hwmon/hwmon*; do " +
            "[ -d \"$h\" ] || continue; " +
            "name=$(cat \"$h/name\" 2>/dev/null); " +
            "for f in \"$h\"/temp*_input; do " +
            "[ -r \"$f\" ] || continue; " +
            "label=$(cat \"${f%_input}_label\" 2>/dev/null); " +
            "score=0; " +
            "if [ \"$name\" = \"coretemp\" ]; then " +
            "  case \"$label\" in \"Package id 0\") score=100;; *) score=80;; esac; " +
            "elif [ \"$name\" = \"thinkpad\" ] && [ \"$label\" = \"CPU\" ]; then score=90; " +
            "else " +
            "  case \"$label\" in *Package*|*package*|*CPU*|*Cpu*|*Tctl*|*Tdie*) score=70;; esac; " +
            "fi; " +
            "[ \"$score\" -gt 0 ] && printf '%03d\\t%s\\t%s\\t%s\\n' \"$score\" \"$f\" \"$name\" \"$label\"; " +
            "done; " +
            "done; " +
            "for z in /sys/class/thermal/thermal_zone*; do " +
            "[ -r \"$z/temp\" ] || continue; " +
            "type=$(cat \"$z/type\" 2>/dev/null); " +
            "score=0; " +
            "case \"$type\" in x86_pkg_temp) score=95;; cpu-thermal|cpu_thermal|cpu) score=75;; soc_thermal|acpitz) score=40;; esac; " +
            "[ \"$score\" -gt 0 ] && printf '%03d\\t%s\\t%s\\t%s\\n' \"$score\" \"$z/temp\" \"$type\" \"\"; " +
            "done) | sort -t '	' -k1,1nr -k2,2"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.applyTempDiscovery(this.text)
        }
    }

    // One-shot check for the installed terminal monitor (btop preferred, htop fallback).
    Process {
        id: monitorDiscovery
        command: ["sh", "-c", "command -v btop >/dev/null 2>&1 && echo btop || (command -v htop >/dev/null 2>&1 && echo htop)"]
        stdout: StdioCollector {
            onStreamFinished: root.monitorTool = this.text.trim()
        }
    }

    Component.onCompleted: {
        if (!tempDiscovery.running)
            tempDiscovery.running = true;
        if (!monitorDiscovery.running)
            monitorDiscovery.running = true;
    }

    function parseCpu(text) {
        const lines = String(text || "").split("\n");
        if (!lines.length || !lines[0].startsWith("cpu "))
            return;
        const fields = lines[0].trim().split(/\s+/).slice(1).map(Number);
        if (fields.length < 4)
            return;
        const idle = (fields[3] || 0) + (fields[4] || 0);
        const total = fields.reduce((sum, value) => sum + (Number.isFinite(value) ? value : 0), 0);
        if (cpuPrevious && total > cpuPrevious.total) {
            const totalDelta = total - cpuPrevious.total;
            const idleDelta = idle - cpuPrevious.idle;
            const usage = Math.max(0, Math.min(100, (1 - idleDelta / totalDelta) * 100));
            cpuPercent = usage;
            cpuReady = true;
            cpuSeverity = SystemThresholds.nextSeverity(
                cpuSeverity, usage,
                SystemThresholds.cpuWarning, SystemThresholds.cpuCritical,
                SystemThresholds.cpuHysteresis
            );
        }
        cpuPrevious = { total: total, idle: idle };
    }
    function parseMemory(text) {
        let total = 0;
        let available = 0;
        for (const line of String(text || "").split("\n")) {
            if (line.startsWith("MemTotal:"))
                total = parseKbLine(line);
            else if (line.startsWith("MemAvailable:"))
                available = parseKbLine(line);
        }
        if (total <= 0)
            return;
        available = Math.max(0, Math.min(total, available));
        memoryTotalKb = total;
        memoryAvailableKb = available;
        memoryUsedKb = total - available;
        const percent = memoryUsedKb / total * 100;
        memoryPercent = percent;
        memorySeverity = SystemThresholds.nextSeverity(
            memorySeverity, percent,
            SystemThresholds.memoryWarning, SystemThresholds.memoryCritical,
            SystemThresholds.memoryHysteresis
        );
    }
    function parseKbLine(line) {
        const match = String(line).match(/:\s*(\d+)/);
        return match ? Number(match[1]) : 0;
    }
    function applyTempDiscovery(text) {
        const candidates = [];
        for (const line of String(text || "").split("\n")) {
            const parts = line.split("\t");
            if (parts.length < 4)
                continue;
            const path = parts[1].trim();
            if (!path)
                continue;
            candidates.push({
                path: path,
                source: parts[2].trim(),
                label: parts[3].trim()
            });
        }
        tempCandidates = candidates;
        tempIndex = 0;
        selectTemperatureCandidate();
    }
    function selectTemperatureCandidate() {
        if (!tempCandidates.length || tempIndex >= tempCandidates.length) {
            tempPath = "";
            tempSupported = false;
            tempSource = "";
            tempLabel = "";
            return;
        }
        const candidate = tempCandidates[tempIndex];
        tempPath = candidate.path;
        tempSource = candidate.source;
        tempLabel = candidate.label;
        tempSupported = true;
        tempSeverity = "normal";
    }
    function advanceTemperatureCandidate() {
        if (tempIndex + 1 >= tempCandidates.length) {
            tempPath = "";
            tempSupported = false;
            return;
        }
        tempIndex += 1;
        selectTemperatureCandidate();
    }
    function parseTemperature(text) {
        const raw = Number(String(text || "").trim());
        if (!Number.isFinite(raw) || raw <= 0 || raw > 200000) {
            advanceTemperatureCandidate();
            return;
        }
        const celsius = raw > 200 ? raw / 1000 : raw;
        if (celsius < 1 || celsius > 150) {
            advanceTemperatureCandidate();
            return;
        }
        tempSupported = true;
        tempCelsius = celsius;
        tempSeverity = SystemThresholds.nextSeverity(
            tempSeverity, celsius,
            SystemThresholds.temperatureWarning, SystemThresholds.temperatureCritical,
            SystemThresholds.temperatureHysteresis
        );
    }
    function launchMonitor() {
        const tool = monitorTool.length > 0 ? monitorTool : "btop";
        Quickshell.execDetached(["kitty", "-e", tool]);
    }
}

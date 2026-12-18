import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.config
import qs.components
import qs.services

// One compact System pill with the fixed reading order:
// audio output, Bluetooth identity, microphone, brightness, CPU, RAM,
// CPU temperature, power profile.
Pill {
    id: root

    property var hiddenSections: []
    property bool policyVisible: true
    readonly property bool profileMenuOpen: OverlayManager.mode === "powerProfile"

    readonly property var sectionIds: [
        "audio", "bluetooth", "microphone", "brightness",
        "cpu", "cpuTemp", "ram", "powerProfile"
    ]
    readonly property var sectionAvailable: ({
        audio: audioSection.available,
        bluetooth: bluetoothSection.available,
        microphone: microphoneSection.available,
        brightness: brightnessSection.available,
        cpu: cpuSection.available,
        ram: ramSection.available,
        cpuTemp: tempSection.available,
        powerProfile: profileSection.available
    })
    readonly property var sectionWidths: ({
        audio: audioSection.implicitWidth,
        bluetooth: bluetoothSection.implicitWidth,
        microphone: microphoneSection.implicitWidth,
        brightness: brightnessSection.implicitWidth,
        cpu: cpuSection.implicitWidth,
        ram: ramSection.implicitWidth,
        cpuTemp: tempSection.implicitWidth,
        powerProfile: profileSection.implicitWidth
    })
    readonly property int shownSectionCount: {
        let count = 0;
        for (const id of sectionIds) {
            if (sectionAvailable[id] && isShown(id))
                count += 1;
        }
        return count;
    }
    readonly property var availableProfiles: {
        const profiles = [
            { value: PowerProfile.PowerSaver, label: "Power saver", icon: "󰾆" },
            { value: PowerProfile.Balanced, label: "Balanced", icon: "󰾅" }
        ];
        if (PowerProfiles.hasPerformanceProfile) {
            profiles.push({
                value: PowerProfile.Performance,
                label: "Performance",
                icon: "󰓅"
            });
        }
        return profiles;
    }
    readonly property string monitorName: SystemStatsService.monitorTool.length > 0
        ? SystemStatsService.monitorTool
        : "btop"

    visible: shownSectionCount > 0 && policyVisible
    paddingLeft: RightBarConfig.pillPaddingLeft
    paddingRight: RightBarConfig.pillPaddingRight
    spacing: RightBarConfig.sectionSpacing

    onShownSectionCountChanged: {
        if ((!profileSection.available || !isShown("powerProfile"))
            && OverlayManager.mode === "powerProfile")
            OverlayManager.close();
    }

    function isShown(id) {
        return !hiddenSections || hiddenSections.indexOf(id) === -1;
    }
    function severityColor(severity) {
        if (severity === "critical")
            return Theme.red;
        if (severity === "warning")
            return Theme.yellow;
        return Theme.text;
    }
    function volumeIcon(percent, muted) {
        if (muted)
            return "󰖁";
        if (percent < 34)
            return "󰕿";
        if (percent < 67)
            return "󰖀";
        return "󰕾";
    }
    function profileDisplayName(profile) {
        switch (profile) {
        case PowerProfile.PowerSaver: return "Power saver";
        case PowerProfile.Performance: return "Performance";
        default: return "Balanced";
        }
    }
    function profileIcon(profile) {
        switch (profile) {
        case PowerProfile.PowerSaver: return "󰾆";
        case PowerProfile.Performance: return "󰓅";
        default: return "󰾅";
        }
    }
    function profileColor(profile) {
        switch (profile) {
        case PowerProfile.PowerSaver: return Theme.green;
        case PowerProfile.Performance: return Theme.red;
        default: return Theme.accentSecondary;
        }
    }
    function degradationText() {
        switch (PowerProfiles.degradationReason) {
        case PerformanceDegradationReason.LapDetected:
            return "Performance degraded: lap detected";
        case PerformanceDegradationReason.HighTemperature:
            return "Performance degraded: high temperature";
        default:
            return PowerProfiles.profile === PowerProfile.Performance
                ? "Performance: no degradation"
                : "No degradation reported";
        }
    }

    // --- Audio output -----------------------------------------------------
    PillSection {
        id: audioSection
        available: AudioService.outputReady
        shown: root.isShown("audio")
        icon: root.volumeIcon(AudioService.outputVolumePercent, AudioService.outputMuted)
        value: AudioService.outputVolumePercent + "%"
        iconColor: AudioService.outputMuted ? Theme.red : Theme.text
        valueColor: Theme.text
        tooltipTitle: "Audio output"
        tooltipBody: {
            const lines = [];
            if (AudioService.outputName.length > 0)
                lines.push(AudioService.outputName);
            lines.push("Volume: " + AudioService.outputVolumePercent + "%"
                + (AudioService.outputMuted ? " (muted)" : ""));
            lines.push("Click: Pavucontrol · Scroll: adjust 5%");
            return lines.join("\n");
        }
        onClicked: Quickshell.execDetached(["pavucontrol"])
        onWheeled: function(delta) {
            AudioService.adjustOutput(delta > 0
                ? RightBarConfig.volumeStep
                : -RightBarConfig.volumeStep);
        }
    }

    // --- Bluetooth headset marker -----------------------------------------
    PillSection {
        id: bluetoothSection
        available: PowerService.bluetoothHeadsetActive
        shown: root.isShown("bluetooth")
        icon: "󰂯"
        iconColor: Theme.accentSecondary
        groupStart: false
        value: ""
        tooltipTitle: "Bluetooth headset"
        tooltipBody: {
            const lines = [];
            lines.push("Output: " + (PowerService.headsetIdentity || AudioService.outputName || "Bluetooth"));
            if (PowerService.headsetBatteryAvailable)
                lines.push("Headset battery: " + PowerService.headsetBatteryPercent + "% (UPower)");
            else
                lines.push("Headset battery: not reported by UPower");
            return lines.join("\n");
        }
        interactive: false
    }

    // --- Microphone -------------------------------------------------------
    PillSection {
        id: microphoneSection
        available: AudioService.inputReady
        shown: root.isShown("microphone")
        icon: AudioService.inputMuted ? "󰍭" : "󰍬"
        iconColor: AudioService.inputMuted ? Theme.red : Theme.text
        value: AudioService.inputVolumePercent + "%"
        tooltipTitle: "Microphone"
        tooltipBody: {
            const lines = [];
            if (AudioService.inputName.length > 0)
                lines.push(AudioService.inputName);
            lines.push("Input: " + AudioService.inputVolumePercent + "%"
                + (AudioService.inputMuted ? " (muted)" : ""));
            lines.push("Click: mute/unmute · Scroll: adjust 5%");
            return lines.join("\n");
        }
        onClicked: AudioService.toggleInputMute()
        onWheeled: function(delta) {
            AudioService.adjustInput(delta > 0
                ? RightBarConfig.volumeStep
                : -RightBarConfig.volumeStep);
        }
    }

    // --- Display brightness ----------------------------------------------
    PillSection {
        id: brightnessSection
        available: BrightnessService.supported
        shown: root.isShown("brightness")
        icon: BrightnessService.percent < 34
            ? "󰃞"
            : (BrightnessService.percent < 67 ? "󰃟" : "󰃠")
        value: BrightnessService.percent + "%"
        groupStart: true
        tooltipTitle: "Display brightness"
        tooltipBody: "Backlight: " + BrightnessService.deviceName + "\n"
            + "Level: " + BrightnessService.percent + "%\n"
            + "Scroll: adjust " + Math.round(RightBarConfig.brightnessStep * 100) + "%"
        interactive: false
        onWheeled: function(delta) {
            BrightnessService.adjust(delta > 0
                ? RightBarConfig.brightnessStep
                : -RightBarConfig.brightnessStep);
        }
    }

    // --- CPU --------------------------------------------------------------
    PillSection {
        id: cpuSection
        available: SystemStatsService.cpuReady
        shown: root.isShown("cpu")
        icon: "󰻠"
        groupStart: true
        iconColor: root.severityColor(SystemStatsService.cpuSeverity)
        value: Math.round(SystemStatsService.cpuPercent) + "%"
        valueColor: root.severityColor(SystemStatsService.cpuSeverity)
        tooltipTitle: "CPU usage"
        tooltipBody: Math.round(SystemStatsService.cpuPercent) + "% busy\n"
            + "Sample: /proc/stat every " + (SystemThresholds.cpuIntervalMs / 1000) + " s\n"
            + "Click: " + root.monitorName + " in Kitty"
        onClicked: SystemStatsService.launchMonitor()
    }

    // --- CPU temperature --------------------------------------------------
    PillSection {
        id: tempSection
        available: SystemStatsService.tempSupported
        shown: root.isShown("cpuTemp")
        icon: "󰔏"
        iconColor: root.severityColor(SystemStatsService.tempSeverity)
        value: Math.round(SystemStatsService.tempCelsius) + "°C"
        valueColor: root.severityColor(SystemStatsService.tempSeverity)
        tooltipTitle: "CPU temperature"
        tooltipBody: SystemStatsService.tempCelsius.toFixed(1) + " °C\n"
            + "Source: " + (SystemStatsService.tempDisplaySource.length > 0
                ? SystemStatsService.tempDisplaySource
                : "unknown") + "\n"
            + "Click: " + root.monitorName + " in Kitty"
        onClicked: SystemStatsService.launchMonitor()
    }

    // --- RAM --------------------------------------------------------------
    PillSection {
        id: ramSection
        available: SystemStatsService.memoryTotalKb > 0
        shown: root.isShown("ram")
        icon: ""
        iconColor: root.severityColor(SystemStatsService.memorySeverity)
        value: Math.round(SystemStatsService.memoryPercent) + "%"
        valueColor: root.severityColor(SystemStatsService.memorySeverity)
        tooltipTitle: "Memory"
        tooltipBody: SystemStatsService.memoryUsedGiB.toFixed(1) + " GiB used / "
            + SystemStatsService.memoryTotalGiB.toFixed(1) + " GiB total\n"
            + SystemStatsService.memoryAvailableGiB.toFixed(1) + " GiB available\n"
            + "Click: " + root.monitorName + " in Kitty"
        onClicked: SystemStatsService.launchMonitor()
    }

    // --- Power profile ----------------------------------------------------
    PillSection {
        id: profileSection
        available: PowerService.powerProfilesAvailable
        shown: root.isShown("powerProfile")
        tooltipSuppressed: root.profileMenuOpen
        icon: root.profileIcon(PowerProfiles.profile)
        iconColor: root.profileColor(PowerProfiles.profile)
        value: ""
        groupStart: true
        tooltipTitle: "Power profile"
        tooltipBody: "Current: " + root.profileDisplayName(PowerProfiles.profile) + "\n"
            + root.degradationText() + "\n"
            + "Available: " + root.availableProfiles.map(p => p.label).join(", ") + "\n"
            + "Click: choose an available profile"
        onClicked: {
            if (OverlayManager.mode === "powerProfile") OverlayManager.close();
            else OverlayManager.open("powerProfile");
        }
    }
}

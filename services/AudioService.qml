pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.config
import qs.services

// Reactive speaker/source levels and the state driving the central-pill OSD.
Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real outputVolume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool outputMuted: sink && sink.audio ? sink.audio.muted : false
    readonly property real inputVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool inputMuted: source && source.audio ? source.audio.muted : false
    readonly property bool outputReady: sink !== null && sink.ready && sink.audio !== null
    readonly property bool inputReady: source !== null && source.ready && source.audio !== null
    readonly property string outputName: sink
        ? (sink.description.length > 0 ? sink.description
            : sink.nickname.length > 0 ? sink.nickname
                : sink.name)
        : ""
    readonly property string inputName: source
        ? (source.description.length > 0 ? source.description
            : source.nickname.length > 0 ? source.nickname
                : source.name)
        : ""
    // Bluetooth identity is derived from the active default sink, never from
    // a hardcoded device name. Quickshell's PipeWire node properties expose
    // bluez node names and device metadata.
    readonly property bool outputIsBluetooth: {
        if (!sink || !sink.ready)
            return false;
        const name = String(sink.name || "").toLowerCase();
        const description = String(sink.description || "").toLowerCase();
        const nickname = String(sink.nickname || "").toLowerCase();
        const props = sink.properties || {};
        const bus = String(props["device.bus"] || "").toLowerCase();
        const icon = String(props["device.icon-name"] || "").toLowerCase();
        const apiAddress = String(props["api.bluez5.address"] || "");
        if (name.indexOf("bluez") !== -1 || name.indexOf("bluetooth") !== -1
            || description.indexOf("bluez") !== -1 || description.indexOf("bluetooth") !== -1
            || nickname.indexOf("bluetooth") !== -1)
            return true;
        if (bus === "bluetooth" || icon.indexOf("bluetooth") !== -1 || apiAddress.length > 0)
            return true;
        return false;
    }
    readonly property int outputVolumePercent: Math.round(outputVolume * 100)
    readonly property int inputVolumePercent: Math.round(inputVolume * 100)
    readonly property real displayBrightness: BrightnessService.level
    readonly property real keyboardBrightness: ratio(keyboardValue.text(), keyboardMax.text())
    readonly property bool keyboardBacklightAvailable: Number(String(keyboardMax.text() || "").trim()) > 0
    property bool outputBaselineReady: false
    property bool inputBaselineReady: false
    property var outputBaselineSink: null
    property var inputBaselineSource: null
    property real previousOutputVolume: 0
    property bool previousOutputMuted: false
    property real previousInputVolume: 0
    property bool previousInputMuted: false
    property bool osdVisible: false
    property string osdKind: "volume"
    property real osdLevel: 0
    property bool osdMuted: false
    property real previousDisplayBrightness: -1
    property real previousKeyboardBrightness: -1
    property int dismissalMs: OverlayConfig.osdDismissDuration

    PwObjectTracker { objects: [root.sink, root.source] }

    // Kernel sysfs files send change notifications; these FileViews are event
    // driven and do not poll brightness in a timer. Display brightness lives
    // in BrightnessService, which also handles dynamic device discovery.
    FileView { id: keyboardValue; path: "/sys/class/leds/tpacpi::kbd_backlight/brightness"; watchChanges: true; printErrors: false; onFileChanged: reload(); onTextChanged: root.inspectKeyboardBrightness() }
    FileView { id: keyboardMax; path: "/sys/class/leds/tpacpi::kbd_backlight/max_brightness"; watchChanges: true; printErrors: false; onFileChanged: reload(); onTextChanged: root.inspectKeyboardBrightness() }

    onSinkChanged: {
        outputBaselineReady = false;
        inspectOutput();
    }
    onSourceChanged: {
        inputBaselineReady = false;
        inspectInput();
    }
    onOutputReadyChanged: {
        outputBaselineReady = false;
        inspectOutput();
    }
    onInputReadyChanged: {
        inputBaselineReady = false;
        inspectInput();
    }
    onOutputVolumeChanged: inspectOutput()
    onOutputMutedChanged: inspectOutput()
    onInputVolumeChanged: inspectInput()
    onInputMutedChanged: inspectInput()
    onDisplayBrightnessChanged: inspectDisplayBrightness()

    Timer {
        id: dismissTimer
        interval: root.dismissalMs
        onTriggered: root.osdVisible = false
    }

    function syncOutputBaseline() {
        previousOutputVolume = outputVolume;
        previousOutputMuted = outputMuted;
        outputBaselineSink = sink;
        outputBaselineReady = true;
    }
    function syncInputBaseline() {
        previousInputVolume = inputVolume;
        previousInputMuted = inputMuted;
        inputBaselineSource = source;
        inputBaselineReady = true;
    }
    function inspectOutput() {
        // A Bluetooth profile change or node rebind can transiently withdraw the
        // sink or expose volume 0 before PipeWire provides the new node's volume.
        // Never turn that transition into a speaker OSD; re-baseline once the
        // output node is actually ready instead.
        if (!outputReady) {
            outputBaselineReady = false;
            outputBaselineSink = null;
            return;
        }
        if (!outputBaselineReady || sink !== outputBaselineSink) {
            syncOutputBaseline();
            return;
        }
        if (Math.abs(outputVolume - previousOutputVolume) < 0.001 && outputMuted === previousOutputMuted) return;
        previousOutputVolume = outputVolume;
        previousOutputMuted = outputMuted;
        present("volume", outputVolume, outputMuted);
    }
    function inspectInput() {
        if (!inputReady) {
            inputBaselineReady = false;
            inputBaselineSource = null;
            return;
        }
        if (!inputBaselineReady || source !== inputBaselineSource) {
            syncInputBaseline();
            return;
        }
        if (Math.abs(inputVolume - previousInputVolume) < 0.001 && inputMuted === previousInputMuted) return;
        previousInputVolume = inputVolume;
        previousInputMuted = inputMuted;
        present("microphone", inputVolume, inputMuted);
    }
    function ratio(value, maximum) {
        const current = Number(String(value || "").trim());
        const max = Number(String(maximum || "").trim());
        return max > 0 ? Math.max(0, Math.min(1, current / max)) : 0;
    }
    function inspectDisplayBrightness() {
        if (!BrightnessService.supported)
            return;
        const level = BrightnessService.level;
        if (previousDisplayBrightness < 0) {
            previousDisplayBrightness = level;
            return;
        }
        if (Math.abs(previousDisplayBrightness - level) < 0.001)
            return;
        previousDisplayBrightness = level;
        notifyBrightness(level);
    }
    function inspectKeyboardBrightness() {
        const level = keyboardBrightness;
        if (Number(String(keyboardMax.text() || "").trim()) <= 0)
            return;
        if (previousKeyboardBrightness < 0) {
            previousKeyboardBrightness = level;
            return;
        }
        if (Math.abs(previousKeyboardBrightness - level) < 0.001)
            return;
        previousKeyboardBrightness = level;
        notifyKeyboardBrightness(level);
    }
    function present(kind, level, muted) {
        if (OverlayManager.mode !== "closed") return;
        osdKind = kind;
        // PipeWire's Quickshell binding exposes the cube-root (visual) volume
        // domain. Keep up to 150% so >100% is displayed rather than clipped.
        const maximum = kind === "volume" ? RightBarConfig.maxVolume : 1.0;
        osdLevel = Math.max(0, Math.min(maximum, Number(level) || 0));
        osdMuted = !!muted;
        osdVisible = true;
        dismissTimer.restart();
    }
    // Called by the volume hotkeys as well as PipeWire changes. The explicit
    // hotkey path keeps the OSD useful when volume is already at its limit and
    // PipeWire therefore emits no new value.
    function showCurrentVolume(): void {
        present("volume", outputVolume, outputMuted);
    }
    function adjustOutputAndPresent(delta: real): void {
        if (!outputReady)
            return;
        const current = Number(sink.audio.volume) || 0;
        const target = clampVolume(Math.round((current + Number(delta || 0)) * 100) / 100);
        sink.audio.volume = target;
        present("volume", target, outputMuted);
    }
    function toggleOutputMuteAndPresent(): void {
        if (!outputReady)
            return;
        const muted = !outputMuted;
        sink.audio.muted = muted;
        present("volume", outputVolume, muted);
    }
    function adjustDisplayBrightness(delta: real): void {
        if (!BrightnessService.supported)
            return;
        const target = Math.max(0, Math.min(1, BrightnessService.level + Number(delta || 0)));
        BrightnessService.adjust(delta);
        notifyBrightness(target);
    }
    function adjustKeyboardBrightness(delta: real): void {
        if (!keyboardBacklightAvailable)
            return;
        const maximum = Number(String(keyboardMax.text() || "").trim());
        const current = Number(String(keyboardValue.text() || "").trim());
        const target = Math.max(0, Math.min(maximum, current + (Number(delta) >= 0 ? 1 : -1)));
        Quickshell.execDetached([
            "brightnessctl", "-q", "-d", "tpacpi::kbd_backlight", "set",
            Number(delta) >= 0 ? "+1" : "1-"
        ]);
        notifyKeyboardBrightness(maximum > 0 ? target / maximum : 0);
    }
    function notifyBrightness(level: real): void {
        if (OverlayManager.mode !== "closed") return;
        osdKind = "brightness";
        osdLevel = Math.max(0, Math.min(1, level));
        osdMuted = false;
        osdVisible = true;
        dismissTimer.restart();
    }
    function notifyKeyboardBrightness(level: real): void {
        if (OverlayManager.mode !== "closed") return;
        osdKind = "keyboard";
        osdLevel = Math.max(0, Math.min(1, level));
        osdMuted = false;
        osdVisible = true;
        dismissTimer.restart();
    }
    function dismiss(): void {
        dismissTimer.stop();
        osdVisible = false;
    }

    // --- Right-bar controls ----------------------------------------------
    function clampVolume(value) {
        return Math.max(0, Math.min(RightBarConfig.maxVolume, Number(value) || 0));
    }
    // Quickshell's PwNodeAudio.volume is the visual (cube-root) domain:
    // it reads cbrt(channelVolumes) and writes volume^3 to PipeWire. Keeping
    // calculations in this domain preserves >100% values and matches
    // wpctl/pavucontrol without an extra manual cube/cube-root conversion.
    function adjustOutput(delta) {
        if (!outputReady)
            return;
        const current = Number(sink.audio.volume) || 0;
        const target = clampVolume(Math.round((current + Number(delta || 0)) * 100) / 100);
        sink.audio.volume = target;
    }
    function adjustInput(delta) {
        if (!inputReady)
            return;
        const current = Number(source.audio.volume) || 0;
        const target = Math.max(0, Math.min(1.5, Math.round((current + Number(delta || 0)) * 100) / 100));
        source.audio.volume = target;
    }
    function toggleInputMute() {
        if (!inputReady)
            return;
        source.audio.muted = !source.audio.muted;
    }
}

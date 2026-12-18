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
    readonly property real displayBrightness: ratio(displayValue.text, displayMax.text)
    readonly property real keyboardBrightness: ratio(keyboardValue.text, keyboardMax.text)
    property bool baselineReady: false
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
    // driven and do not poll brightness in a timer.
    FileView { id: displayValue; path: "/sys/class/backlight/intel_backlight/brightness"; watchChanges: true; onTextChanged: root.inspectBrightness("brightness") }
    FileView { id: displayMax; path: "/sys/class/backlight/intel_backlight/max_brightness"; watchChanges: true; onTextChanged: root.inspectBrightness("brightness") }
    FileView { id: keyboardValue; path: "/sys/class/leds/tpacpi::kbd_backlight/brightness"; watchChanges: true; onTextChanged: root.inspectBrightness("keyboard") }
    FileView { id: keyboardMax; path: "/sys/class/leds/tpacpi::kbd_backlight/max_brightness"; watchChanges: true; onTextChanged: root.inspectBrightness("keyboard") }

    onSinkChanged: baselineReady = false
    onSourceChanged: baselineReady = false
    onOutputVolumeChanged: inspectOutput()
    onOutputMutedChanged: inspectOutput()
    onInputVolumeChanged: inspectInput()
    onInputMutedChanged: inspectInput()

    Timer {
        id: dismissTimer
        interval: root.dismissalMs
        onTriggered: root.osdVisible = false
    }

    function syncBaseline() {
        previousOutputVolume = outputVolume;
        previousOutputMuted = outputMuted;
        previousInputVolume = inputVolume;
        previousInputMuted = inputMuted;
        baselineReady = true;
    }
    function inspectOutput() {
        if (!baselineReady) { syncBaseline(); return; }
        if (Math.abs(outputVolume - previousOutputVolume) < 0.001 && outputMuted === previousOutputMuted) return;
        previousOutputVolume = outputVolume;
        previousOutputMuted = outputMuted;
        present("volume", outputVolume, outputMuted);
    }
    function inspectInput() {
        if (!baselineReady) { syncBaseline(); return; }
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
    function inspectBrightness(kind) {
        const level = kind === "brightness" ? displayBrightness : keyboardBrightness;
        const maximum = Number(String(kind === "brightness" ? displayMax.text : keyboardMax.text).trim());
        if (maximum <= 0) return;
        if (kind === "brightness") {
            if (previousDisplayBrightness < 0) { previousDisplayBrightness = level; return; }
            if (Math.abs(previousDisplayBrightness - level) < 0.001) return;
            previousDisplayBrightness = level;
        } else {
            if (previousKeyboardBrightness < 0) { previousKeyboardBrightness = level; return; }
            if (Math.abs(previousKeyboardBrightness - level) < 0.001) return;
            previousKeyboardBrightness = level;
        }
        if (OverlayManager.mode !== "closed") return;
        osdKind = kind;
        osdLevel = level;
        osdMuted = false;
        osdVisible = true;
        dismissTimer.restart();
    }
    function present(kind, level, muted) {
        if (OverlayManager.mode !== "closed") return;
        osdKind = kind;
        // PipeWire can report speaker volume above 1.0 (100%); retain up to
        // 150% so the OSD can show its overdrive range instead of clipping it.
        const maximum = kind === "volume" ? 1.5 : 1.0;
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
}

pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.config

// One native MPRIS selection and one peak monitor are shared by all media UI.
Singleton {
    id: root

    readonly property var currentPlayer: selectPlayer()
    readonly property bool isPlaying: currentPlayer ? currentPlayer.isPlaying : false
    // Reject unsupported lengths and sentinel values (for example INT64_MAX/1e6
    // => 153722867280 seconds) used by live streams; a real track fits in a year.
    readonly property real maximumFiniteDuration: 365 * 24 * 60 * 60
    readonly property bool hasFiniteDuration: hasFiniteDurationFor(currentPlayer)
    readonly property bool isLiveStream: !!currentPlayer && !hasFiniteDuration

    // The monitor listens to the actual default output sink only while an
    // MPRIS player is Playing. Quickshell reports channel peaks on a 0..1 scale.
    readonly property var channelPeaks: sinkPeak.peaks
    readonly property var leftPeak: peakForChannel(PwAudioChannel.FrontLeft, 0)
    readonly property var rightPeak: peakForChannel(PwAudioChannel.FrontRight, 1)
    readonly property var peak: combinedPeak(channelPeaks)
    property var peakHistory: []

    PwNodePeakMonitor {
        id: sinkPeak
        node: Pipewire.defaultAudioSink
        enabled: root.isPlaying && node !== null
    }

    onChannelPeaksChanged: recordPeakSample()
    function combinedPeak(values) {
        if (!values || typeof values.length !== "number" || values.length === 0)
            return 0;

        let peak = 0;
        for (const channelPeak of values)
            peak = Math.max(peak, Number(channelPeak) || 0);
        return peak;
    }

    function peakForChannel(channel, fallbackIndex) {
        const channels = sinkPeak.channels || [];
        const peaks = sinkPeak.peaks || [];
        if (peaks.length === 0)
            return 0;

        const channelIndex = channels.indexOf(channel);
        const index = channelIndex >= 0 ? channelIndex : fallbackIndex;
        const value = peaks[index];
        return value === undefined ? 0 : Math.max(0, Number(value) || 0);
    }

    function smoothPeak(previous, current) {
        // Attack follows new sound quickly; release decays over several samples.
        const response = current > previous ? 0.72 : 0.38;
        return previous + (current - previous) * response;
    }

    function recordPeakSample() {
        const currentPeaks = sinkPeak.peaks || [];
        if (!root.isPlaying || !sinkPeak.enabled || currentPeaks.length === 0)
            return;

        const previous = root.peakHistory.length
            ? root.peakHistory[root.peakHistory.length - 1]
            : {
                left: Number(root.leftPeak) || 0,
                right: Number(root.rightPeak) || 0,
                peak: Number(root.peak) || 0
            };
        const left = root.smoothPeak(previous.left, Number(root.leftPeak) || 0);
        const right = root.smoothPeak(previous.right, Number(root.rightPeak) || 0);
        const sample = { left: left, right: right, peak: Math.max(left, right) };
        const history = root.peakHistory.slice();

        if (history.length === 0) {
            // Seed the strip so the waveform fills its width from the first
            // real sample instead of drawing a short startup fragment.
            for (let i = 0; i < CenterConfig.waveformHistoryLength; ++i)
                history.push(sample);
        } else {
            history.push(sample);
            while (history.length > CenterConfig.waveformHistoryLength)
                history.shift();
        }

        root.peakHistory = history;
    }

    function isValidFiniteDuration(value) {
        const seconds = Number(value);
        return Number.isFinite(seconds) && seconds > 0 && seconds <= root.maximumFiniteDuration;
    }

    function hasFiniteDurationFor(player) {
        return !!player
            && player.lengthSupported === true
            && root.isValidFiniteDuration(player.length);
    }

    function usablePlayer(player) {
        if (!player)
            return false;

        const name = String(player.dbusName || "").toLowerCase();
        const identity = String(player.identity || "").toLowerCase();
        return !name.includes("playerctld") && !identity.includes("playerctld");
    }

    function selectPlayer() {
        const players = Mpris.players.values;

        // Playing sources always win. Preserve the first useful paused source
        // for panels when no player is currently playing.
        for (const player of players) {
            if (root.usablePlayer(player) && player.isPlaying)
                return player;
        }
        for (const player of players) {
            if (root.usablePlayer(player))
                return player;
        }
        return null;
    }
}

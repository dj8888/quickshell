pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// One native MPRIS selection and one peak monitor are shared by all media UI.
Singleton {
    id: root

    readonly property var currentPlayer: selectPlayer()
    readonly property bool isPlaying: currentPlayer ? currentPlayer.isPlaying : false

    // PwNodePeakMonitor exposes both the maximum and per-channel amplitudes.
    // Combining channels keeps the compact display active for stereo or mono.
    readonly property var channelPeaks: sinkPeak.peaks
    readonly property real peak: combinedPeak(channelPeaks)

    PwNodePeakMonitor {
        id: sinkPeak
        node: Pipewire.defaultAudioSink
        enabled: root.isPlaying && node !== null
    }

    function combinedPeak(values) {
        if (!values || values.length === 0)
            return 0;

        let peak = 0;
        for (const channelPeak of values)
            peak = Math.max(peak, Number(channelPeak) || 0);
        return peak;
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

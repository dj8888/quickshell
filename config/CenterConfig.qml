pragma Singleton

import Quickshell
import qs.config

// Geometry and formatting used by the compact center pill.
Singleton {
    readonly property int horizontalPadding: 11
    readonly property int sectionSpacing: 10
    readonly property int waveformWidth: 38
    readonly property int waveformHeight: 20
    readonly property int waveformStrokeWidth: 2
    // Keep a short sample trail and smooth it into a compact set of points.
    readonly property int waveformHistoryLength: 13
    readonly property int waveformCurvePoints: 9
    readonly property real waveformEndAmplitude: 0.10
    readonly property real waveformDeviationRatio: 0.35
    readonly property real waveformNoiseFloor: 0.0002
    readonly property real waveformRootWeight: 0.5
    readonly property real waveformLinearWeight: 0.5
    readonly property real waveformMaximumAmplitude: 0.9
    readonly property string clockTimeFormat: "HH:mm"
    readonly property string clockDateFormat: "ddd / dd"
    readonly property int clockTimeSize: Theme.fontSize + 3
    readonly property int clockDateSize: Theme.fontSizeSmall + 2
    readonly property int clockTextSpacing: 7
    readonly property int clockPrecision: SystemClock.Minutes
}

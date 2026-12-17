pragma Singleton

import Quickshell

// Geometry and formatting used by the compact center pill.
Singleton {
    readonly property int horizontalPadding: 11
    readonly property int sectionSpacing: 10
    readonly property int waveformWidth: 38
    readonly property int waveformHeight: 20
    readonly property real waveformSensitivity: 0.68
    readonly property int waveformAttackMs: 45
    readonly property int waveformReleaseMs: 130
    readonly property int waveformPhaseMs: 1000
    readonly property string clockTimeFormat: "HH:mm"
    readonly property string clockDateFormat: "ddd / dd"
    readonly property int clockTimeSize: 18
    readonly property int clockDateSize: 11
    readonly property int clockTextSpacing: 7
    readonly property int clockPrecision: SystemClock.Minutes
}

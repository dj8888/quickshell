import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.config
import qs.services

Item {
    id: root

    visible: MediaService.isPlaying
    implicitWidth: visible ? CenterConfig.waveformWidth : 0
    implicitHeight: CenterConfig.waveformHeight

    property real phase: 0
    readonly property real targetPeak: scaledPeak(MediaService.peak)
    property real visualPeak: targetPeak

    Behavior on visualPeak {
        NumberAnimation {
            duration: root.targetPeak > root.visualPeak
                ? CenterConfig.waveformAttackMs
                : CenterConfig.waveformReleaseMs
            easing.type: Easing.OutCubic
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Theme.textBright
            strokeWidth: 1.8
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            startX: 0
            startY: root.height / 2

            // Each cubic segment makes one rounded crest and trough. The
            // varying heights create six clear peaks while staying one path.
            PathCubic {
                x: root.width / 6; y: root.height / 2
                control1X: root.width / 30
                control1Y: root.height / 2 - root.waveHeight(0)
                control2X: root.width / 15
                control2Y: root.height / 2 + root.waveHeight(0) * 0.72
            }
            PathCubic {
                x: root.width / 3; y: root.height / 2
                control1X: root.width * 0.21
                control1Y: root.height / 2 - root.waveHeight(1) * 0.78
                control2X: root.width * 0.26
                control2Y: root.height / 2 + root.waveHeight(1)
            }
            PathCubic {
                x: root.width / 2; y: root.height / 2
                control1X: root.width * 0.38
                control1Y: root.height / 2 - root.waveHeight(2)
                control2X: root.width * 0.44
                control2Y: root.height / 2 + root.waveHeight(2) * 0.66
            }
            PathCubic {
                x: root.width * 2 / 3; y: root.height / 2
                control1X: root.width * 0.55
                control1Y: root.height / 2 - root.waveHeight(3) * 0.68
                control2X: root.width * 0.61
                control2Y: root.height / 2 + root.waveHeight(3)
            }
            PathCubic {
                x: root.width * 5 / 6; y: root.height / 2
                control1X: root.width * 0.72
                control1Y: root.height / 2 - root.waveHeight(4)
                control2X: root.width * 0.77
                control2Y: root.height / 2 + root.waveHeight(4) * 0.72
            }
            PathCubic {
                x: root.width; y: root.height / 2
                control1X: root.width * 0.88
                control1Y: root.height / 2 - root.waveHeight(5) * 0.74
                control2X: root.width * 0.94
                control2Y: root.height / 2 + root.waveHeight(5)
            }
        }
    }

    function scaledPeak(rawPeak) {
        const normalized = Math.max(0, Math.min(1, Number(rawPeak) || 0));
        // The sub-linear curve gives quiet material more visible movement.
        return Math.pow(normalized, CenterConfig.waveformSensitivity);
    }

    function waveHeight(index) {
        const shape = [0.82, 1.0, 0.70, 0.92, 0.64, 0.86][index];
        const motion = 0.82 + 0.18 * Math.sin(root.phase + index * 1.3);
        const amplitude = 2.0 + root.visualPeak * (root.height * 0.43);
        return amplitude * shape * motion;
    }

    // This is a low-cost animated amplitude envelope, not an FFT visualization.
    NumberAnimation on phase {
        from: 0
        to: Math.PI * 2
        duration: CenterConfig.waveformPhaseMs
        loops: Animation.Infinite
        running: root.visible
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}

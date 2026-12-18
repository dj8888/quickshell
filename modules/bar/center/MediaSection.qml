import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

Item {
    id: root

    visible: MediaService.isPlaying
    opacity: AudioService.osdVisible ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    implicitWidth: visible ? CenterConfig.waveformWidth : 0
    implicitHeight: CenterConfig.waveformHeight

    Canvas {
        id: waveform
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Threaded

        Connections {
            target: MediaService
            function onPeakHistoryChanged() { waveform.requestPaint(); }
        }

        onPaint: {
            const context = getContext("2d");
            context.clearRect(0, 0, width, height);

            const samples = MediaService.peakHistory;
            if (!samples || samples.length < 2)
                return;

            const points = [];
            const curvePointCount = Math.min(CenterConfig.waveformCurvePoints, samples.length);
            const centerLine = height / 2;
            const amplitudeRange = height * 0.46;
            const maxY = height - CenterConfig.waveformStrokeWidth / 2;
            const minY = CenterConfig.waveformStrokeWidth / 2;
            let rollingMean = 0;
            for (const sample of samples)
                rollingMean += sample.peak;
            rollingMean /= samples.length;
            let variance = 0;
            for (const sample of samples) {
                const delta = sample.peak - rollingMean;
                variance += delta * delta;
            }
            const recentSpread = Math.sqrt(variance / samples.length);
            // Normalize against the recent dynamics, not a fraction of the
            // average level. Otherwise steady passages (often later in a
            // track) collapse into a nearly flat line. The separate mapped
            // amplitude below still scales the shape by actual audio level.
            const deviationScale = Math.max(CenterConfig.waveformNoiseFloor * 4, recentSpread * 1.25);

            for (let i = 0; i < curvePointCount; ++i) {
                const samplePosition = i * (samples.length - 1) / (curvePointCount - 1);
                const centerIndex = Math.round(samplePosition);
                const firstIndex = Math.max(0, centerIndex - 1);
                const lastIndex = Math.min(samples.length - 1, centerIndex + 1);
                let weightedPeak = 0;
                let weightTotal = 0;

                for (let sampleIndex = firstIndex; sampleIndex <= lastIndex; ++sampleIndex) {
                    const weight = 1 / (1 + Math.abs(sampleIndex - samplePosition));
                    weightedPeak += samples[sampleIndex].peak * weight;
                    weightTotal += weight;
                }

                const smoothedPeak = weightTotal > 0 ? weightedPeak / weightTotal : 0;
                const x = width * i / (curvePointCount - 1);
                // Plot each measured point relative to the recent average.
                // This lets the audio samples choose where peaks and troughs
                // land instead of forcing a repeating alternating pattern.
                const deviation = Math.max(-1, Math.min(1,
                    (smoothedPeak - rollingMean) / deviationScale));
                const magnitude = root.mapAmplitude(smoothedPeak);
                const endpointScale = i === 0 || i === curvePointCount - 1
                    ? CenterConfig.waveformEndAmplitude
                    : 1;
                points.push({
                    x: x,
                    y: Math.max(minY, Math.min(maxY,
                        centerLine - deviation * magnitude * endpointScale * amplitudeRange))
                });
            }

            context.beginPath();
            context.moveTo(points[0].x, points[0].y);

            // Catmull-Rom samples converted to cubic Béziers make one smooth,
            // continuous path through the recent PipeWire amplitude envelope.
            for (let i = 0; i < points.length - 1; ++i) {
                const p0 = points[Math.max(0, i - 1)];
                const p1 = points[i];
                const p2 = points[i + 1];
                const p3 = points[Math.min(points.length - 1, i + 2)];

                const c1x = p1.x + (p2.x - p0.x) / 6;
                const c1y = p1.y + (p2.y - p0.y) / 6;
                const c2x = p2.x - (p3.x - p1.x) / 6;
                const c2y = p2.y - (p3.y - p1.y) / 6;

                context.bezierCurveTo(
                    c1x, Math.max(minY, Math.min(maxY, c1y)),
                    c2x, Math.max(minY, Math.min(maxY, c2y)),
                    p2.x, p2.y
                );
            }

            context.strokeStyle = Theme.text;
            context.lineWidth = CenterConfig.waveformStrokeWidth;
            context.lineCap = "round";
            context.lineJoin = "round";
            context.stroke();
        }
    }

    function mapAmplitude(rawPeak) {
        const floor = CenterConfig.waveformNoiseFloor;
        const normalized = Math.max(0, Math.min(1, Number(rawPeak) || 0));
        if (normalized <= floor)
            return 0;

        const aboveFloor = (normalized - floor) / (1 - floor);
        const mapped = CenterConfig.waveformRootWeight * Math.sqrt(aboveFloor)
            + CenterConfig.waveformLinearWeight * aboveFloor;
        // The square-root term reveals quieter audio while the linear term
        // preserves separation between stronger peaks instead of flattening
        // the whole waveform near full height.
        return mapped * CenterConfig.waveformMaximumAmplitude;
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

Item {
    id: root
    property bool embedded: false
    property var player: MediaService.currentPlayer

    readonly property int artworkSize: root.embedded ? 170 : 150
    readonly property bool isPlaying: root.player ? root.player.isPlaying : false
    readonly property bool hasFiniteDuration: MediaService.hasFiniteDurationFor(root.player)
    readonly property bool isLiveStream: !!root.player && !root.hasFiniteDuration
    readonly property string albumText: root.player ? (root.player.trackAlbum || "") : ""

    ColumnLayout {
        anchors.fill: parent
        spacing: root.embedded ? 14 : 10

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 20

            Rectangle {
                id: albumArt
                Layout.preferredWidth: root.artworkSize
                Layout.preferredHeight: root.artworkSize
                radius: 16
                color: Theme.overlayElevated
                clip: true
                Image {
                    id: coverArt
                    anchors.fill: parent
                    source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    text: "♫"
                    color: Theme.textSecondary
                    font.pixelSize: 48
                    visible: coverArt.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 7
                Item { Layout.fillHeight: true }
                Text {
                    Layout.fillWidth: true
                    text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
                    color: Theme.textBright
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayTitleSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: root.player ? (root.player.trackArtist || "Unknown artist") : "Start playback in an application"
                    color: Theme.text
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayTextSize
                    elide: Text.ElideRight
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: root.isLiveStream || root.albumText.length > 0

                    Rectangle {
                        visible: root.isLiveStream
                        Layout.preferredHeight: 20
                        Layout.preferredWidth: liveBadgeRow.implicitWidth + 16
                        radius: 10
                        color: Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.12)
                        border.width: 1
                        border.color: Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.35)

                        Row {
                            id: liveBadgeRow
                            anchors.centerIn: parent
                            spacing: 6

                            Rectangle {
                                id: liveDot
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: Theme.red
                                opacity: 1

                                SequentialAnimation {
                                    id: liveDotPulse
                                    loops: Animation.Infinite
                                    running: root.isLiveStream && root.isPlaying
                                    NumberAnimation {
                                        target: liveDot
                                        property: "opacity"
                                        to: 0.3
                                        duration: 650
                                        easing.type: Easing.InOutSine
                                    }
                                    NumberAnimation {
                                        target: liveDot
                                        property: "opacity"
                                        to: 1.0
                                        duration: 650
                                        easing.type: Easing.InOutSine
                                    }
                                    onRunningChanged: if (!running) liveDot.opacity = 1
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "LIVE"
                                color: Theme.red
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.5
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.albumText
                        color: Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: Theme.overlayMutedSize
                        elide: Text.ElideRight
                        visible: root.albumText.length > 0
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Item {
                id: progressTrack
                Layout.fillWidth: true
                height: 22
                activeFocusOnTab: root.player && root.player.canSeek && root.hasFiniteDuration
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Left) root.seekBy(-10);
                    else if (event.key === Qt.Key_Right) root.seekBy(10);
                    else if (event.key === Qt.Key_Home) root.seekTo(0);
                    else if (event.key === Qt.Key_End) root.seekTo(1);
                    else return;
                    event.accepted = true;
                }
                Canvas {
                    id: progressWave
                    anchors.fill: parent
                    antialiasing: true
                    renderStrategy: Canvas.Threaded
                    readonly property bool playbackActive: root.player ? root.player.isPlaying : false

                    onPlaybackActiveChanged: requestPaint()
                    Connections {
                        target: MediaService
                        function onPeakHistoryChanged() { progressWave.requestPaint(); }
                    }
                    Connections {
                        target: root
                        function onPositionChanged() { progressWave.requestPaint(); }
                        function onPlayerChanged() { progressWave.requestPaint(); }
                        function onHasFiniteDurationChanged() { progressWave.requestPaint(); }
                        function onIsLiveStreamChanged() { progressWave.requestPaint(); }
                    }
                    onPaint: {
                        const context = getContext("2d");
                        context.clearRect(0, 0, width, height);
                        const history = MediaService.peakHistory || [];
                        const live = root.isLiveStream;
                        const progressWidth = live ? width : width * root.progressRatio();
                        const drawableWidth = live ? width : progressWidth;
                        const center = height / 2;
                        const amplitudeRange = height * 0.46;
                        const minY = CenterConfig.waveformStrokeWidth / 2;
                        const maxY = height - minY;

                        context.lineWidth = 2;
                        context.lineCap = "round";
                        context.lineJoin = "round";
                        context.beginPath();
                        context.moveTo(0, center);
                        context.lineTo(width, center);
                        context.strokeStyle = Theme.overlayElevated;
                        context.stroke();

                        if (history.length === 0)
                            return;

                        const pointCount = Math.max(2, Math.min(CenterConfig.waveformCurvePoints, history.length));
                        let rollingMean = 0;
                        for (const sample of history)
                            rollingMean += sample.peak;
                        rollingMean = history.length ? rollingMean / history.length : 0;
                        let variance = 0;
                        for (const sample of history) {
                            const delta = sample.peak - rollingMean;
                            variance += delta * delta;
                        }
                        const recentSpread = history.length ? Math.sqrt(variance / history.length) : 0;
                        // Match the compact waveform's adaptive contrast so
                        // the played portion remains visible through quieter
                        // or more even sections of a track.
                        const deviationScale = Math.max(CenterConfig.waveformNoiseFloor * 4, recentSpread * 1.25);
                        const points = [];
                        for (let i = 0; i < pointCount; ++i) {
                            const samplePosition = i * (history.length - 1) / (pointCount - 1);
                            const centerIndex = Math.round(samplePosition);
                            const firstIndex = Math.max(0, centerIndex - 1);
                            const lastIndex = Math.min(history.length - 1, centerIndex + 1);
                            let weightedPeak = 0;
                            let weightTotal = 0;
                            for (let sampleIndex = firstIndex; sampleIndex <= lastIndex; ++sampleIndex) {
                                const weight = 1 / (1 + Math.abs(sampleIndex - samplePosition));
                                weightedPeak += history[sampleIndex].peak * weight;
                                weightTotal += weight;
                            }
                            const smoothedPeak = weightTotal > 0 ? weightedPeak / weightTotal : 0;
                            const deviation = Math.max(-1, Math.min(1,
                                (smoothedPeak - rollingMean) / deviationScale));
                            const magnitude = root.mapAmplitude(smoothedPeak);
                            const endFactor = i === 0 || i === pointCount - 1
                                ? CenterConfig.waveformEndAmplitude : 1;
                            const y = center - deviation * magnitude * endFactor * amplitudeRange;
                            points.push({
                                x: drawableWidth * i / (pointCount - 1),
                                y: Math.max(minY, Math.min(maxY, y))
                            });
                        }
                        function tracePath() {
                            context.beginPath();
                            context.moveTo(points[0].x, points[0].y);
                            for (let i = 0; i < points.length - 1; ++i) {
                                const p0 = points[Math.max(0, i - 1)];
                                const p1 = points[i];
                                const p2 = points[i + 1];
                                const p3 = points[Math.min(points.length - 1, i + 2)];
                                context.bezierCurveTo(p1.x + (p2.x - p0.x) / 6, p1.y + (p2.y - p0.y) / 6,
                                                      p2.x - (p3.x - p1.x) / 6, p2.y - (p3.y - p1.y) / 6,
                                                      p2.x, p2.y);
                            }
                        }
                        if (live) {
                            if (history.length > 1) {
                                tracePath();
                                context.strokeStyle = Theme.text;
                                context.stroke();
                            }
                        } else if (!playbackActive && progressWidth > 1) {
                            context.beginPath();
                            context.moveTo(0, center);
                            context.lineTo(progressWidth, center);
                            context.strokeStyle = Theme.text;
                            context.stroke();
                        } else if (history.length > 1 && progressWidth > 1) {
                            tracePath();
                            context.strokeStyle = Theme.text;
                            context.stroke();
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.player && root.player.canSeek && root.hasFiniteDuration
                    onClicked: root.seekTo(mouse.x / width)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: root.formatTime(root.position)
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.overlayMutedSize
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: root.hasFiniteDuration ? root.formatTime(root.player.length) : "--:--"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.overlayMutedSize
                    visible: !root.isLiveStream
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: root.embedded ? 7 : 11
            SeekButton {
                icon: "↶"
                enabled: root.player && root.player.canSeek && root.hasFiniteDuration
                onClicked: root.seekBy(-10)
            }
            OverlayButton {
                label: "󰒮"
                labelSize: 29
                controlWidth: root.embedded ? 42 : 50
                controlHeight: 46
                enabled: root.player && root.player.canGoPrevious
                onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
            }
            OverlayButton {
                id: playPauseButton
                label: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
                selected: true
                labelSize: 27
                controlWidth: root.embedded ? 46 : 52
                controlHeight: 46
                enabled: root.player && root.player.canTogglePlaying
                onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
            }
            OverlayButton {
                label: "󰒭"
                labelSize: 29
                controlWidth: root.embedded ? 42 : 50
                controlHeight: 46
                enabled: root.player && root.player.canGoNext
                onClicked: if (root.player && root.player.canGoNext) root.player.next()
            }
            SeekButton {
                icon: "↷"
                enabled: root.player && root.player.canSeek && root.hasFiniteDuration
                onClicked: root.seekBy(10)
            }
        }
    }

    property real position: root.player ? root.player.position : 0
    Timer {
        interval: 500
        repeat: true
        running: root.player && root.player.isPlaying
        onTriggered: if (root.player) root.position = root.player.position
    }

    Component.onCompleted: Qt.callLater(function() {
        if (root.player && root.player.canTogglePlaying)
            playPauseButton.forceActiveFocus();
        else if (root.player && root.player.canSeek && root.hasFiniteDuration)
            progressTrack.forceActiveFocus();
    })

    function progressRatio() {
        if (!root.hasFiniteDuration || !root.player || root.player.length <= 0) return 0;
        return Math.max(0, Math.min(1, root.position / root.player.length));
    }
    function mapAmplitude(rawPeak) {
        const floor = CenterConfig.waveformNoiseFloor;
        const normalized = Math.max(0, Math.min(1, Number(rawPeak) || 0));
        if (normalized <= floor)
            return 0;

        const aboveFloor = (normalized - floor) / (1 - floor);
        const mapped = CenterConfig.waveformRootWeight * Math.sqrt(aboveFloor)
            + CenterConfig.waveformLinearWeight * aboveFloor;
        return mapped * CenterConfig.waveformMaximumAmplitude;
    }
    function seekTo(ratio) {
        if (!root.player || !root.player.canSeek || !root.hasFiniteDuration)
            return;
        const clamped = Math.max(0, Math.min(1, Number(ratio) || 0));
        root.position = root.player.length * clamped;
        root.player.position = root.position;
    }
    function seekBy(seconds) {
        if (!root.player || !root.player.canSeek || !root.hasFiniteDuration)
            return;

        let target = Math.max(0, root.position + Number(seconds || 0));
        target = Math.min(target, root.player.length);

        root.position = target;
        root.player.position = target;
    }
    function formatTime(seconds) {
        const numeric = Number(seconds);
        const value = Number.isFinite(numeric) ? Math.max(0, Math.floor(numeric)) : 0;
        return Math.floor(value / 60) + ":" + String(value % 60).padStart(2, "0");
    }
}

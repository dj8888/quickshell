import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.components
import qs.services

// Quickshell lock screen surface.
//
// One surface is created per output by WlSessionLock; `root.screen` identifies
// the output this surface covers. The primary output (screens[0]) receives the
// full wallpaper-led composition (clock, authentication panel, optional Now
// Playing). Secondary outputs receive a simplified, centered presentation that
// still provides a clear secure lock state.
//
// The design stays within the established Quickshell aesthetic: the desktop
// wallpaper, Theme.qml tokens, Adwaita Sans typography and the Material
// Ocean / Nord palette. No new color palette or decorative identity is
// introduced.
WlSessionLockSurface {
    id: root

    readonly property bool primaryInputSurface: Quickshell.screens.length > 0
        && screen && screen.name === Quickshell.screens[0].name

    readonly property var player: MediaService.currentPlayer
    readonly property string mediaTitle: player ? String(player.trackTitle || "").trim() : ""
    readonly property string mediaArtist: player ? String(player.trackArtist || "").trim() : ""
    readonly property string mediaAlbum: player ? String(player.trackAlbum || "").trim() : ""
    readonly property bool hasMediaMetadata: mediaTitle.length > 0 || mediaArtist.length > 0
    readonly property bool showMedia: LockConfig.showNowPlaying && player !== null && hasMediaMetadata
    readonly property real mediaArtSize: Math.round(Math.max(62, Math.min(LockConfig.nowPlayingArtSize,
        Math.min(root.height * 0.078, root.width * 0.055))))
    readonly property real progressRatio: player && player.lengthSupported && player.length > 0
        ? Math.max(0, Math.min(1, Number(player.position) / Number(player.length))) : 0

    readonly property int authPanelWidth: Math.round(Math.min(LockConfig.authPanelWidth,
        Math.max(290, root.width * 0.36), Math.max(260, root.width - 80)))
    readonly property string primaryDisplayName: Quickshell.screens.length > 0
        ? Quickshell.screens[0].name : "the primary display"
    // Shared vertical center for the clock and authentication zones so the
    // hero band frames the wallpaper's central focal point.
    readonly property real heroCenterY: Math.round(root.height * 0.33)

    readonly property string statusText: LockService.authenticationMessage || ""
    readonly property bool statusIsError: {
        const message = root.statusText;
        return message.indexOf("Incorrect") >= 0
            || message.indexOf("Enter your password") >= 0
            || message.indexOf("PAM error") >= 0
            || message.indexOf("timed out") >= 0
            || message.indexOf("Could not start") >= 0
            || message.indexOf("Authentication failed") >= 0
            || message.indexOf("temporarily unavailable") >= 0;
    }
    readonly property bool statusIsProgress: root.statusText.indexOf("Authenticating") >= 0
        || root.statusText.indexOf("Securing") >= 0

    function formatTime(seconds) {
        const total = Math.max(0, Math.round(Number(seconds) || 0));
        const minutes = Math.floor(total / 60);
        const remainder = total % 60;
        return minutes + ":" + (remainder < 10 ? "0" : "") + remainder;
    }

    // ------------------------------------------------------------------
    // Background: desktop wallpaper with controlled dimming, a restrained
    // radial vignette and a soft lower gradient so the lower media card
    // stays readable without obscuring the wallpaper.
    // ------------------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: Theme.black
    }

    Image {
        id: wallpaper
        anchors.fill: parent
        source: "file://" + LockConfig.wallpaperPath
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, LockConfig.dimOverlayAlpha / 255)
    }

    Canvas {
        id: vignette
        anchors.fill: parent
        onPaint: {
            const context = getContext("2d");
            const w = width;
            const h = height;
            context.clearRect(0, 0, w, h);
            if (w <= 0 || h <= 0)
                return;

            const vignetteGradient = context.createRadialGradient(
                w * 0.44, h * 0.40, Math.min(w, h) * 0.12,
                w * 0.44, h * 0.40, Math.max(w, h) * 0.78);
            vignetteGradient.addColorStop(0.00, "rgba(0, 0, 0, 0)");
            vignetteGradient.addColorStop(0.58, "rgba(0, 0, 0, 0.12)");
            vignetteGradient.addColorStop(1.00, "rgba(0, 0, 0, 0.56)");
            context.fillStyle = vignetteGradient;
            context.fillRect(0, 0, w, h);

            const lowerGradient = context.createLinearGradient(0, h * 0.68, 0, h);
            lowerGradient.addColorStop(0.0, "rgba(0, 0, 0, 0)");
            lowerGradient.addColorStop(1.0, "rgba(0, 0, 0, 0.34)");
            context.fillStyle = lowerGradient;
            context.fillRect(0, h * 0.68, w, h * 0.32);
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
    }

    // ------------------------------------------------------------------
    // Primary output: wallpaper-led, asymmetric editorial composition.
    // ------------------------------------------------------------------
    Item {
        id: primary
        anchors.fill: parent
        visible: root.primaryInputSurface

        // Left editorial block: large clock, date and session identity.
        Column {
            id: clockZone
            anchors.left: parent.left
            anchors.leftMargin: Math.round(Math.min(110, Math.max(36, root.width * 0.065)))
            y: Math.round(root.heroCenterY - height / 2) + entranceShift
            spacing: 4
            visible: root.width >= 520
            property real entranceShift: 6
            opacity: 0
            Component.onCompleted: {
                opacity = 1;
                entranceShift = 0;
            }
            Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            Behavior on entranceShift { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            Text {
                id: clock
                text: ClockService.timeText()
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: Math.round(Math.min(LockConfig.clockSize,
                    Math.max(56, Math.min(root.height * 0.135, root.width * 0.075))))
                font.weight: Font.Light
            }

            Text {
                id: dateLine
                anchors.left: parent.left
                anchors.leftMargin: 4
                text: Qt.locale().toString(ClockService.now, "dddd, d MMMM yyyy")
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: LockConfig.dateSize
                font.weight: Font.DemiBold
            }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 4
                spacing: 9
                Rectangle {
                    width: 20
                    height: 2
                    radius: 1
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.accentSecondary
                    opacity: 0.85
                }
                Text {
                    text: Quickshell.env("USER")
                    color: Theme.text
                    opacity: 0.86
                    font.family: Theme.uiFontFamily
                    font.pixelSize: LockConfig.secondarySize
                    font.weight: Font.Medium
                }
            }
        }

        // Right authentication card: compact SpaceBlack surface on the
        // existing card/overlay tokens, with a restrained depth shadow.
        Item {
            id: authFrame
            width: root.authPanelWidth
            height: authContent.implicitHeight + 52
            anchors.right: parent.right
            anchors.rightMargin: Math.round(Math.min(74, Math.max(24, root.width * 0.055)))
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Math.round(root.heroCenterY - root.height / 2) + entranceShift
            property real entranceShift: 8
            property real nudge: 0
            opacity: 0
            transform: Translate { x: authFrame.nudge }
            Component.onCompleted: {
                opacity = 1;
                entranceShift = 0;
            }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Behavior on entranceShift { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
            Connections {
                target: root
                function onStatusIsErrorChanged() {
                    if (root.statusIsError)
                        nudgeAnimation.restart();
                }
            }
            SequentialAnimation {
                id: nudgeAnimation
                NumberAnimation { target: authFrame; property: "nudge"; to: -4; duration: 55; easing.type: Easing.OutQuad }
                NumberAnimation { target: authFrame; property: "nudge"; to: 3; duration: 65; easing.type: Easing.InOutQuad }
                NumberAnimation { target: authFrame; property: "nudge"; to: 0; duration: 85; easing.type: Easing.OutCubic }
            }

            RectangularShadow {
                anchors.fill: parent
                radius: LockConfig.authPanelRadius
                blur: 34
                spread: 1
                offset: Qt.vector2d(0, 10)
                color: Qt.rgba(0, 0, 0, 0.46)
                antialiasing: true
            }

            Rectangle {
                id: authPanel
                anchors.fill: parent
                radius: LockConfig.authPanelRadius
                color: Theme.cardBackground
                border.width: Theme.borderWidth
                border.color: Theme.cardBorder
            }

            ColumnLayout {
                id: authContent
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 26
                spacing: 12

                // Lock identity.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 11
                        color: Theme.overlaySelected
                        border.width: 1
                        border.color: Theme.overlayBorder

                        Text {
                            anchors.centerIn: parent
                            text: "\u{F023}"
                            color: Theme.accentSecondary
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: Quickshell.env("USER")
                            color: Theme.textBright
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 17
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: "Locked session"
                            color: Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }

                // Password input: designed field (not a stock TextField),
                // masked input, focus ring, Enter submission and readable
                // loading/error states.
                Rectangle {
                    id: passwordField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 12
                    color: Theme.black
                    border.width: 1
                    border.color: root.statusIsError
                        ? Theme.red
                        : (passwordInput.activeFocus ? Theme.accentSecondary : Theme.cardBorder)
                    opacity: LockService.authenticating ? 0.72 : 1

                    Behavior on border.color { ColorAnimation { duration: Theme.fastDuration } }
                    Behavior on opacity { NumberAnimation { duration: Theme.fastDuration } }

                    TextInput {
                        id: passwordInput
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.textBright
                        selectionColor: Theme.accentSecondary
                        selectedTextColor: Theme.black
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 16
                        echoMode: TextInput.Password
                        passwordCharacter: "●"
                        enabled: LockService.acceptsAuthentication && !LockService.authenticating
                        activeFocusOnTab: enabled
                        focus: LockService.acceptsAuthentication
                        clip: true

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !passwordInput.text && !passwordInput.activeFocus
                                && !LockService.authenticating
                            text: LockService.secure ? "Enter password" : "Securing session…"
                            color: Theme.textSecondary
                            font: passwordInput.font
                        }

                        Keys.onReturnPressed: submit()
                        Keys.onEnterPressed: submit()
                        function submit() {
                            const value = passwordInput.text;
                            passwordInput.clear();
                            LockService.submitPassword(value);
                        }
                        Component.onCompleted: if (LockService.acceptsAuthentication && root.primaryInputSurface)
                            forceActiveFocus()

                        Connections {
                            target: LockService
                            function onSecureChanged() {
                                if (LockService.acceptsAuthentication && root.primaryInputSurface)
                                    passwordInput.forceActiveFocus();
                            }
                            function onAwaitingPamInputChanged() {
                                if (LockService.awaitingPamInput && root.primaryInputSurface)
                                    passwordInput.forceActiveFocus();
                            }
                        }
                    }

                    // Quiet busy bar while PAM is working; no geometry changes
                    // in the field or surrounding layout.
                    Rectangle {
                        visible: LockService.authenticating
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 1
                        height: 2
                        radius: 1
                        color: Theme.accentSecondary
                        opacity: 0.75
                    }
                }

                // Fixed-height status slot so feedback never resizes the card.
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 18

                    Text {
                        anchors.fill: parent
                        visible: root.statusText.length > 0
                        text: root.statusText
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: root.statusIsError ? Theme.red
                            : root.statusIsProgress ? Theme.accentSecondary : Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 12
                        Behavior on color { ColorAnimation { duration: Theme.fastDuration } }
                    }
                }

                // Truthful keyboard hint (no unimplemented fingerprint claim).
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8
                    opacity: LockService.authenticating ? 0.4 : 1
                    Behavior on opacity { NumberAnimation { duration: Theme.fastDuration } }

                    Rectangle {
                        visible: LockService.secure
                        implicitWidth: 28
                        implicitHeight: 19
                        radius: 5
                        color: Theme.neutralHover
                        border.width: 1
                        border.color: Theme.neutralBorder

                        Text {
                            anchors.centerIn: parent
                            text: "↵"
                            color: Theme.textSecondary
                            font.family: Theme.uiFontFamily
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: LockService.secure ? "Press Enter to unlock" : "Waiting for all displays to lock"
                        color: Theme.textSecondary
                        font.family: Theme.uiFontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }

        // ------------------------------------------------------------------
        // Optional compact Now Playing card (reuses MediaService / MPRIS).
        // Hidden without meaningful metadata; stays readable when paused.
        // ------------------------------------------------------------------
        Item {
            id: nowPlayingZone
            readonly property bool mediaVisible: root.showMedia && root.height >= 520
            width: Math.min(LockConfig.nowPlayingWidth, Math.max(280, root.width - 96))
            height: nowPlayingCard.height
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(Math.max(20, Math.min(48, root.height * 0.044)))
            visible: opacity > 0
            opacity: 0
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Component.onCompleted: if (mediaVisible) opacity = 1
            onMediaVisibleChanged: opacity = mediaVisible ? 1 : 0

            RectangularShadow {
                anchors.fill: nowPlayingCard
                radius: Theme.cardRadius
                blur: 24
                spread: 1
                offset: Qt.vector2d(0, 7)
                color: Qt.rgba(0, 0, 0, 0.40)
                antialiasing: true
            }

            Rectangle {
                id: nowPlayingCard
                width: parent.width
                height: nowPlayingContent.implicitHeight + 28
                radius: Theme.cardRadius
                color: Theme.cardBackground
                border.width: Theme.borderWidth
                border.color: Theme.cardBorder

                ColumnLayout {
                    id: nowPlayingContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 14
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        ClippingRectangle {
                            id: artBox
                            Layout.preferredWidth: root.mediaArtSize
                            Layout.preferredHeight: root.mediaArtSize
                            implicitWidth: root.mediaArtSize
                            implicitHeight: root.mediaArtSize
                            radius: 12
                            color: Theme.overlayElevated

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
                                visible: coverArt.status !== Image.Ready
                                text: "\u{F001}"
                                color: Theme.textSecondary
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Math.round(root.mediaArtSize * 0.34)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: root.mediaTitle.length > 0 ? root.mediaTitle : root.mediaArtist
                                color: Theme.textBright
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: root.mediaArtist.length > 0
                                text: root.mediaArtist
                                color: Theme.textSecondary
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: root.mediaAlbum.length > 0
                                text: root.mediaAlbum
                                color: Theme.neutralTextSecondary
                                font.family: Theme.uiFontFamily
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Item { Layout.preferredHeight: 2 }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 4
                                radius: 2
                                color: Theme.neutralBorder

                                Rectangle {
                                    width: parent.width * root.progressRatio
                                    height: parent.height
                                    radius: parent.radius
                                    color: Theme.accentSecondary
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                OverlayButton {
                                    label: "\u{F04AE}"
                                    fontFamily: Theme.iconFontFamily
                                    labelSize: 18
                                    controlWidth: 30
                                    controlHeight: 30
                                    keyboardFocusable: false
                                    enabled: root.player && root.player.canGoPrevious
                                    onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                                }
                                OverlayButton {
                                    label: root.player && root.player.isPlaying ? "\u{F03E4}" : "\u{F040A}"
                                    fontFamily: Theme.iconFontFamily
                                    labelSize: 20
                                    controlWidth: 36
                                    controlHeight: 36
                                    keyboardFocusable: false
                                    enabled: root.player && root.player.canTogglePlaying
                                    onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
                                }
                                OverlayButton {
                                    label: "\u{F04AD}"
                                    fontFamily: Theme.iconFontFamily
                                    labelSize: 18
                                    controlWidth: 30
                                    controlHeight: 30
                                    keyboardFocusable: false
                                    enabled: root.player && root.player.canGoNext
                                    onClicked: if (root.player && root.player.canGoNext) root.player.next()
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    Layout.maximumWidth: 132
                                    text: (root.player && root.player.isPlaying ? "Playing" : "Paused")
                                        + ((root.player && root.player.lengthSupported && root.player.length > 0)
                                            ? " · " + root.formatTime(root.player.position) + " / " + root.formatTime(root.player.length)
                                            : "")
                                    color: Theme.textSecondary
                                    font.family: Theme.uiFontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------
    // Secondary outputs: simplified, centered secure presentation.
    // ------------------------------------------------------------------
    Item {
        id: secondary
        anchors.fill: parent
        visible: !root.primaryInputSurface

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10
            opacity: 0
            Component.onCompleted: opacity = 1
            Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 44
                implicitHeight: 44
                radius: 12
                color: Theme.cardBackground
                border.width: 1
                border.color: Theme.cardBorder

                Text {
                    anchors.centerIn: parent
                    text: "\u{F023}"
                    color: Theme.accentSecondary
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 18
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: ClockService.timeText()
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: Math.round(Math.min(72, Math.max(44, root.height * 0.09)))
                font.weight: Font.Light
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.locale().toString(ClockService.now, "dddd, d MMMM")
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: LockConfig.secondarySize + 1
                font.weight: Font.DemiBold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: LockService.acceptsAuthentication
                text: "Authenticate on primary display (" + root.primaryDisplayName + ")"
                color: Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: LockConfig.secondarySize
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                visible: root.statusText.length > 0
                text: root.statusText
                color: root.statusIsError ? Theme.red : Theme.textSecondary
                font.family: Theme.uiFontFamily
                font.pixelSize: LockConfig.secondarySize - 1
            }
        }
    }
}

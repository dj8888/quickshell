import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

WlSessionLockSurface {
    id: root
    color: Theme.black

    readonly property bool primaryInputSurface: Quickshell.screens.length > 0
        && screen && screen.name === Quickshell.screens[0].name

    Image {
        anchors.fill: parent
        source: "file://" + LockConfig.wallpaperPath
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: status === Image.Ready
    }
    Rectangle {
        anchors.fill: parent
        color: "#B0000000"
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: Math.min(460, parent.width - 48)
        spacing: 16

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: ClockService.timeText()
            color: Theme.textBright
            font.family: Theme.uiFontFamily
            font.pixelSize: Math.min(100, root.height * 0.13)
            font.weight: Font.Light
        }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Qt.locale().toString(ClockService.now, "dddd, d MMMM yyyy")
            color: Theme.text
            font.family: Theme.uiFontFamily
            font.pixelSize: 20
        }
        Text {
            Layout.fillWidth: true
            topPadding: 16
            horizontalAlignment: Text.AlignHCenter
            text: Quickshell.env("USER")
            color: Theme.textBright
            font.family: Theme.uiFontFamily
            font.pixelSize: 17
            font.weight: Font.Medium
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 54
            radius: 12
            color: Theme.black
            border.width: 1
            border.color: LockService.acceptsAuthentication ? Theme.neutralBorder : Theme.cardBorder
            visible: root.primaryInputSurface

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
                Component.onCompleted: if (LockService.acceptsAuthentication) forceActiveFocus()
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
        }
        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            horizontalAlignment: Text.AlignHCenter
            text: LockService.authenticationMessage
            color: LockService.authenticationMessage.indexOf("Incorrect") >= 0
                || LockService.authenticationMessage.indexOf("PAM error") >= 0
                ? Theme.red : Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 14
        }
        Text {
            Layout.fillWidth: true
            visible: !root.primaryInputSurface
            horizontalAlignment: Text.AlignHCenter
            text: "Enter your password on " + (Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "the primary display")
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 13
        }
        Text {
            Layout.fillWidth: true
            visible: !LockService.secure
            horizontalAlignment: Text.AlignHCenter
            text: "Waiting for all displays to lock"
            color: Theme.textSecondary
            font.family: Theme.uiFontFamily
            font.pixelSize: 12
        }
    }
}

pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import qs.config
import qs.modules.lockscreen

// The WlSessionLock stays in the long-lived singleton and is a Reloadable
// Quickshell object. Never put it in a Loader or set locked=false on failure.
Singleton {
    id: root

    readonly property bool locked: sessionLock.locked
    readonly property bool secure: sessionLock.secure
    readonly property bool acceptsAuthentication: locked && secure
    // PAM keeps a conversation active while it waits for the next response.
    // That state is not busy from the user's perspective: the password field
    // must be usable again for a second PAM prompt.
    readonly property bool authenticating: pam.active && !awaitingPamInput
    readonly property bool awaitingPamInput: pamWaitingForInput
    readonly property string pamPrompt: currentPamPrompt
    property string authenticationMessage: ""
    property string pendingSecret: ""
    property bool pamWaitingForInput: false
    property string currentPamPrompt: ""
    // Set only after PAM reports Success. The actual Wayland unlock runs on a
    // later event-loop turn so it cannot re-enter a PAM or lock signal handler.
    property bool pamAuthorizedUnlock: false
    property bool abortingForTimeout: false

    WlSessionLock {
        id: sessionLock
        surface: Component { LockSurface {} }
    }

    PamContext {
        id: pam
        config: LockConfig.pamService
        user: Quickshell.env("USER")

        onMessageChanged: {
            if (messageIsError)
                root.authenticationMessage = message;
        }
        // Quickshell emits pamMessage after message/responseRequired have been
        // updated, so this is the reliable point to answer the PAM prompt.
        onPamMessage: {
            console.info("[LockService] PAM message; responseRequired=" + responseRequired
                         + " responseVisible=" + responseVisible);
            if (!responseRequired) {
                if (messageIsError)
                    root.authenticationMessage = message;
                return;
            }

            root.currentPamPrompt = message || "Enter authentication response";
            if (root.pendingSecret.length > 0) {
                root.sendPendingSecret();
            } else {
                // Handles a second prompt (for example, a PAM stack that asks
                // for more than one credential) without leaving a dead spinner.
                root.pamWaitingForInput = true;
                root.authenticationMessage = root.currentPamPrompt;
            }
        }
        onCompleted: function(result) {
            authenticationTimeout.stop();
            root.pendingSecret = "";
            root.pamWaitingForInput = false;
            root.currentPamPrompt = "";
            console.info("[LockService] PAM completed: " + PamResult.toString(result));
            if (root.abortingForTimeout) {
                root.abortingForTimeout = false;
                feedbackTimer.restart();
                return;
            }
            if (result === PamResult.Success) {
                root.pamAuthorizedUnlock = true;
                if (sessionLock.secure) {
                    root.authenticationMessage = "";
                    unlockTimer.start();
                } else {
                    // Success is remembered, but unlock remains impossible
                    // until the compositor confirms every display is covered.
                    root.authenticationMessage = "Securing display…";
                }
            } else {
                root.pamAuthorizedUnlock = false;
                root.authenticationMessage = result === PamResult.Failed
                    ? "Incorrect password. Try again."
                    : result === PamResult.MaxTries
                        ? "Authentication temporarily unavailable."
                        : "Authentication failed. Try again.";
                feedbackTimer.restart();
            }
        }
        onError: function(error) {
            authenticationTimeout.stop();
            root.pendingSecret = "";
            root.pamWaitingForInput = false;
            root.currentPamPrompt = "";
            root.pamAuthorizedUnlock = false;
            if (root.abortingForTimeout)
                return;
            console.warn("[LockService] PAM error: " + PamError.toString(error));
            root.authenticationMessage = "PAM error: " + PamError.toString(error);
            feedbackTimer.restart();
        }
    }

    Timer {
        id: unlockTimer
        interval: 0
        repeat: false
        onTriggered: {
            if (root.pamAuthorizedUnlock && sessionLock.locked && sessionLock.secure) {
                root.pamAuthorizedUnlock = false;
                root.authenticationMessage = "";
                console.info("[LockService] PAM success and secure session confirmed; unlocking");
                sessionLock.locked = false;
            }
        }
    }

    Timer {
        id: authenticationTimeout
        interval: LockConfig.authenticationTimeout
        repeat: false
        onTriggered: {
            if (pam.active) {
                console.warn("[LockService] PAM conversation timed out; aborting authentication");
                root.abortingForTimeout = true;
                pam.abort();
                root.pendingSecret = "";
                root.pamAuthorizedUnlock = false;
                root.pamWaitingForInput = false;
                root.currentPamPrompt = "";
                root.authenticationMessage = "Authentication timed out. Try again.";
            }
        }
    }

    Timer {
        id: feedbackTimer
        interval: LockConfig.feedbackDuration
        onTriggered: {
            if (!pam.active && !root.pamAuthorizedUnlock)
                root.authenticationMessage = "";
        }
    }

    Connections {
        target: sessionLock
        function onSecureStateChanged() {
            console.info("[LockService] session secure=" + sessionLock.secure);
            if (sessionLock.secure && root.pamAuthorizedUnlock) {
                root.authenticationMessage = "";
                unlockTimer.start();
            }
        }
        function onLockStateChanged() {
            console.info("[LockService] session locked=" + sessionLock.locked);
            if (!sessionLock.locked) {
                unlockTimer.stop();
                authenticationTimeout.stop();
                if (pam.active)
                    pam.abort();
                root.pendingSecret = "";
                root.pamWaitingForInput = false;
                root.currentPamPrompt = "";
                root.pamAuthorizedUnlock = false;
                root.authenticationMessage = "";
            }
        }
    }

    function requestLock() {
        if (sessionLock.locked)
            return;
        root.pendingSecret = "";
        root.pamAuthorizedUnlock = false;
        root.pamWaitingForInput = false;
        root.currentPamPrompt = "";
        root.abortingForTimeout = false;
        authenticationTimeout.stop();
        root.authenticationMessage = "";
        console.info("[LockService] requesting Wayland session lock");
        sessionLock.locked = true;
    }

    function submitPassword(password) {
        if (!acceptsAuthentication || String(password).length === 0)
            return false;

        if (pam.active) {
            if (!root.pamWaitingForInput || !pam.responseRequired)
                return false;
            root.pamWaitingForInput = false;
            root.currentPamPrompt = "";
            root.authenticationMessage = "Authenticating…";
            authenticationTimeout.restart();
            console.info("[LockService] responding to a follow-up PAM prompt");
            pam.respond(String(password));
            return true;
        }

        root.authenticationMessage = "Authenticating…";
        root.pendingSecret = String(password);
        root.pamWaitingForInput = false;
        root.currentPamPrompt = "";
        root.abortingForTimeout = false;
        if (!pam.start()) {
            root.pendingSecret = "";
            root.authenticationMessage = "Could not start PAM authentication.";
            feedbackTimer.restart();
            return false;
        }
        authenticationTimeout.restart();
        root.sendPendingSecret();
        return true;
    }

    function sendPendingSecret() {
        if (!pam.active || !pam.responseRequired || root.pendingSecret.length === 0)
            return;
        const response = root.pendingSecret;
        root.pendingSecret = "";
        root.pamWaitingForInput = false;
        root.currentPamPrompt = "";
        root.authenticationMessage = "Authenticating…";
        authenticationTimeout.restart();
        console.info("[LockService] responding to PAM prompt");
        pam.respond(response);
    }

    IpcHandler {
        target: "locker"
        function lock(): void { root.requestLock(); }
        function status(): string {
            return (root.secure ? "secure" : root.locked ? "locking" : "unlocked")
                + ";pam=" + (pam.active ? "active" : "idle")
                + ";authorizedUnlock=" + (root.pamAuthorizedUnlock ? "pending" : "no");
        }
    }
}

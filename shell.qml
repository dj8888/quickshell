import Quickshell
import qs.modules.bar
import qs.modules.overlay
import qs.modules.notifications
import qs.services

ShellRoot {
    // Eagerly own the notification D-Bus service and secure lock owner in the
    // long-lived shell root, rather than creating either from a temporary UI.
    readonly property var notificationService: NotificationService
    readonly property var lockService: LockService

    Bar { id: bar }
    OverlayHost { compactWidth: bar.centerPillWidth }
    NotificationHost {}
    PowerPanelHost {
        compactWidth: bar.powerPillWidth
        profileAnchorRightOffset: bar.profileAnchorRightOffset
        profileCompactWidth: bar.profileAnchorWidth
    }
}

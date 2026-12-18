pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQml
import QtQml.Models
import qs.config

// One native freedesktop notification server, plus bounded in-memory history
// and shared center/DND state. Notification objects remain owned by the server.
Singleton {
    id: root

    property bool centerVisible: false
    property bool dndEnabled: false
    property int revision: 0
    property var popupIds: []
    property var receivedAt: ({})
    property var connectedIds: ({})
    property var clearRequestedIds: ({})
    property var history: []

    readonly property var liveNotifications: notificationServer.trackedNotifications.values
    readonly property int activeCount: liveNotifications.length
    readonly property var groupedNotifications: buildGroups(false)
    readonly property var recentHistory: history.filter(item => !item.active)
    readonly property var popupGroups: dndEnabled || LockService.locked
        ? [] : buildGroups(true).slice(0, NotificationConfig.maxVisiblePopups)

    NotificationServer {
        id: notificationServer
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        bodyImagesSupported: false
        bodyHyperlinksSupported: false
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: true

        onNotification: function(notification) {
            if (!notification)
                return;
            notification.tracked = true;
            root.noteNotification(notification);
        }
    }

    function stableKey(notification) {
        const desktop = String(notification.desktopEntry || "").trim().toLowerCase();
        if (desktop.length > 0)
            return "desktop:" + desktop;
        const app = String(notification.appName || "").trim().toLowerCase();
        return app.length > 0 ? "app:" + app : "unknown";
    }

    function appLabel(notification) {
        return String(notification.appName || notification.desktopEntry || "Notification");
    }

    function noteNotification(notification) {
        const id = Number(notification.id);
        receivedAt[id] = Date.now();
        receivedAt = Object.assign({}, receivedAt);
        if (!connectedIds[id]) {
            connectedIds[id] = true;
            connectedIds = Object.assign({}, connectedIds);
            const captured = notification;
            notification.closed.connect(function(reason) {
                root.noteClosed(id, captured, reason);
            });
        }

        upsertHistory(notification, true);
        if (!notification.lastGeneration && !dndEnabled && !LockService.locked) {
            if (!popupIds.includes(id))
                popupIds = popupIds.concat([id]);
        }
        revision++;
    }

    function noteClosed(id, captured, reason) {
        const stillTracked = liveNotifications.some(item => Number(item.id) === id);
        if (stillTracked)
            return; // A replacement with the same ID is still live.
        popupIds = popupIds.filter(value => value !== id);
        if (clearRequestedIds[id]) {
            delete clearRequestedIds[id];
            clearRequestedIds = Object.assign({}, clearRequestedIds);
            delete receivedAt[id];
            delete connectedIds[id];
            receivedAt = Object.assign({}, receivedAt);
            connectedIds = Object.assign({}, connectedIds);
            revision++;
            return;
        }
        upsertHistory(captured, false);
        delete receivedAt[id];
        delete connectedIds[id];
        receivedAt = Object.assign({}, receivedAt);
        connectedIds = Object.assign({}, connectedIds);
        revision++;
    }

    function upsertHistory(notification, active) {
        const id = Number(notification.id);
        const entry = {
            id: id,
            key: stableKey(notification),
            appName: appLabel(notification),
            appIcon: String(notification.appIcon || ""),
            summary: String(notification.summary || ""),
            body: String(notification.body || ""),
            image: String(notification.image || ""),
            urgency: Number(notification.urgency),
            timestamp: receivedAt[id] || Date.now(),
            active: active
        };
        const next = history.slice();
        const existing = next.findIndex(item => item.id === id);
        if (existing >= 0)
            next[existing] = entry;
        else
            next.unshift(entry);
        history = next.slice(0, NotificationConfig.historyLimit);
    }

    function buildGroups(popupsOnly) {
        // revision is intentionally read so model updates from the server and
        // close callbacks invalidate this computed grouping.
        const ignored = revision;
        const groups = new Map();
        for (const notification of liveNotifications) {
            const id = Number(notification.id);
            if (popupsOnly && !popupIds.includes(id))
                continue;
            const key = stableKey(notification);
            if (!groups.has(key)) {
                groups.set(key, {
                    key: key,
                    appName: appLabel(notification),
                    items: [],
                    latestAt: 0,
                    urgency: notification.urgency
                });
            }
            const group = groups.get(key);
            const at = receivedAt[id] || 0;
            group.items.push({ notification: notification, timestamp: at });
            group.latestAt = Math.max(group.latestAt, at);
            if (notification.urgency === NotificationUrgency.Critical)
                group.urgency = NotificationUrgency.Critical;
        }

        const result = [];
        for (const group of groups.values()) {
            group.items.sort((a, b) => b.timestamp - a.timestamp);
            const critical = group.items.filter(item => item.notification.urgency === NotificationUrgency.Critical);
            // A critical event remains the visible representative of its app
            // group until it is explicitly handled.
            const prominent = critical.length > 0 ? critical : group.items;
            group.latest = prominent.length > 0 ? prominent[0].notification : null;
            group.count = group.items.length;
            result.push(group);
        }
        result.sort((a, b) => {
            if (a.urgency === NotificationUrgency.Critical && b.urgency !== NotificationUrgency.Critical)
                return -1;
            if (b.urgency === NotificationUrgency.Critical && a.urgency !== NotificationUrgency.Critical)
                return 1;
            return b.latestAt - a.latestAt;
        });
        return result;
    }

    function toggleCenter() {
        if (LockService.locked)
            return;
        centerVisible = !centerVisible;
    }

    function openCenter() {
        if (!LockService.locked)
            centerVisible = true;
    }

    function closeCenter() { centerVisible = false; }
    function toggleDnd() { setDnd(!dndEnabled); }
    function setDnd(enabled) {
        dndEnabled = Boolean(enabled);
        if (dndEnabled)
            popupIds = [];
        revision++;
    }

    function dismissAll() {
        const current = liveNotifications.slice();
        for (const notification of current) {
            clearRequestedIds[Number(notification.id)] = true;
            notification.dismiss();
        }
        clearRequestedIds = Object.assign({}, clearRequestedIds);
        popupIds = [];
        history = [];
        revision++;
    }

    function dismissGroup(group) {
        if (!group)
            return;
        for (const item of group.items)
            item.notification.dismiss();
    }

    function removeHistory(id) {
        history = history.filter(item => item.id !== Number(id));
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleCenter(); }
        function open(): void { root.openCenter(); }
        function close(): void { root.closeCenter(); }
        function toggleDnd(): void { root.toggleDnd(); }
        function setDnd(enabled: bool): void { root.setDnd(enabled); }
        function dndState(): bool { return root.dndEnabled; }
        function clearAll(): void { root.dismissAll(); }
    }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (LockService.locked)
                root.closeCenter();
            root.revision++;
        }
    }
}

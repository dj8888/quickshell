pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQml
import QtQml.Models
import qs.config

// One native freedesktop notification server, one unified inbox and a single
// service-owned expiration clock. Notification objects remain owned by the
// server; notifications are tracked until they are dismissed or expire.
Singleton {
    id: root

    property bool centerVisible: false
    property bool dndEnabled: false
    property int revision: 0

    // Presentation state. popupIds holds the notifications currently shown as
    // floating popups. presentedPopupIds records every notification that has
    // already been presented as a popup so closing the center never replays
    // old popups. ids are cleaned when the notification closes.
    property var popupIds: []
    property var presentedPopupIds: ({})

    // Metadata keyed by notification id.
    property var receivedAt: ({})
    property var receivedSeq: ({})
    property int seqCounter: 0
    property var connectedIds: ({})
    property var clearRequestedIds: ({})

    // Optional bounded snapshot of closed notifications (kept in the model so
    // the feed and any future history surface share one source of truth).
    property var history: []

    // Expiration timers: id -> {
    //     notification, groupKey, remaining, deadline, reasons: { ... }
    // }
    // reasons is a set of pause sources ("hover", "center", "locked"). A timer
    // only runs while the set is empty; removing one reason cannot resume a
    // timer that is still paused by another source.
    property var timerState: ({})
    property int timerCount: 0
    property var hoveredGroups: ({})

    // Set only while a popup inline-reply field requests keyboard input so
    // ordinary popups never take keyboard focus.
    property bool popupReplyRequested: false

    readonly property var liveNotifications: notificationServer.trackedNotifications.values
    readonly property int activeCount: liveNotifications.length
    readonly property var groupedNotifications: buildGroups(false)
    readonly property var popupGroups: (dndEnabled || LockService.locked || centerVisible)
        ? [] : buildGroups(true).slice(0, NotificationConfig.maxVisiblePopups)

    // Defaults mirror the original SwayNC configuration:
    // timeout = 10s, timeout-low = 5s, timeout-critical = 0 (never expire).
    readonly property int defaultTimeoutMs: 10000
    readonly property int lowTimeoutMs: 5000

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

    // One declarative, service-owned ticker drives every expiration deadline.
    // It only runs while at least one timer exists.
    Timer {
        id: expirationTicker
        interval: 200
        repeat: true
        running: root.timerCount > 0
        onTriggered: root.tickExpirations()
    }

    // ------------------------------------------------------------------
    // Identity / grouping
    // ------------------------------------------------------------------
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

    // Semantic tone: 0 normal (neutral), 1 informational (blue),
    // 2 warning (amber), 3 critical (red).
    function toneFor(notification) {
        if (!notification)
            return 0;
        const urgency = Number(notification.urgency);
        if (urgency === NotificationUrgency.Critical)
            return 3;
        const hints = notification.hints || {};
        const explicit = String(hints["x-quickshell-urgency"] || hints["x-qs-urgency"] || "").toLowerCase();
        if (explicit === "warning" || explicit === "warn" || explicit === "error")
            return 2;
        const category = String(hints["category"] || "").toLowerCase();
        if (category.indexOf("warning") >= 0 || category.indexOf("error") >= 0)
            return 2;
        if (urgency === NotificationUrgency.Low)
            return 1;
        return 0;
    }

    function buildGroups(popupsOnly) {
        // revision invalidates this computed grouping when notifications arrive
        // or close.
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
                    latestSeq: 0,
                    tone: 0
                });
            }
            const group = groups.get(key);
            const seq = Number(receivedSeq[id] || 0);
            group.items.push({
                notification: notification,
                timestamp: receivedAt[id] || 0,
                seq: seq
            });
            group.latestSeq = Math.max(group.latestSeq, seq);
            group.tone = Math.max(group.tone, toneFor(notification));
        }

        const result = [];
        for (const group of groups.values()) {
            group.items.sort((a, b) => b.seq - a.seq);
            group.latest = group.items.length > 0 ? group.items[0].notification : null;
            group.count = group.items.length;
            group.otherItems = group.items.slice(1);
            result.push(group);
        }
        // Newest-first chronological ordering across the whole inbox.
        result.sort((a, b) => b.latestSeq - a.latestSeq);
        return result;
    }

    // ------------------------------------------------------------------
    // Notification lifecycle
    // ------------------------------------------------------------------
    function noteNotification(notification) {
        const id = Number(notification.id);
        receivedAt[id] = Date.now();
        receivedAt = Object.assign({}, receivedAt);
        seqCounter++;
        receivedSeq[id] = seqCounter;
        receivedSeq = Object.assign({}, receivedSeq);

        if (!connectedIds[id]) {
            connectedIds[id] = true;
            connectedIds = Object.assign({}, connectedIds);
            const captured = notification;
            notification.closed.connect(function(reason) {
                root.noteClosed(id, captured, reason);
            });
        }

        upsertHistory(notification, true);

        // Only genuinely new notifications that have never been presented as a
        // popup, while no center/DND/lock suppression is active, produce one.
        if (!notification.lastGeneration && !presentedPopupIds[id]
                && !centerVisible && !dndEnabled && !LockService.locked) {
            presentedPopupIds[id] = true;
            presentedPopupIds = Object.assign({}, presentedPopupIds);
            popupIds = popupIds.concat([id]);
        }

        armTimer(notification);
        revision++;
    }

    function noteClosed(id, captured, reason) {
        removeTimer(id);

        // A replacement notification with the same id may already be live.
        const stillTracked = liveNotifications.some(item => Number(item.id) === id);
        if (stillTracked)
            return;

        popupIds = popupIds.filter(value => value !== id);
        if (popupIds.length === 0)
            popupReplyRequested = false;

        delete presentedPopupIds[id];
        presentedPopupIds = Object.assign({}, presentedPopupIds);
        delete receivedAt[id];
        delete receivedSeq[id];
        delete connectedIds[id];
        receivedAt = Object.assign({}, receivedAt);
        receivedSeq = Object.assign({}, receivedSeq);
        connectedIds = Object.assign({}, connectedIds);

        // A group that vanishes while the pointer is over it must not leave a
        // stale hover pause behind for future notifications of the same app.
        if (captured) {
            const key = stableKey(captured);
            if (!liveNotifications.some(item => stableKey(item) === key)) {
                delete hoveredGroups[key];
                hoveredGroups = Object.assign({}, hoveredGroups);
            }
        }

        if (clearRequestedIds[id]) {
            delete clearRequestedIds[id];
            clearRequestedIds = Object.assign({}, clearRequestedIds);
            revision++;
            return;
        }
        upsertHistory(captured, false);
        revision++;
    }

    function upsertHistory(notification, active) {
        if (!notification)
            return;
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
            tone: toneFor(notification),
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

    function removeHistory(id) {
        history = history.filter(item => item.id !== Number(id));
    }

    // ------------------------------------------------------------------
    // Expiration timers (service-owned)
    // ------------------------------------------------------------------
    function resolveTimeoutMs(notification) {
        const urgency = Number(notification.urgency);
        // Critical notifications are persistent (SwayNC timeout-critical = 0).
        if (urgency === NotificationUrgency.Critical)
            return 0;
        // Quickshell 0.3.2 passes the org.freedesktop.Notifications Notify
        // timeout straight through: the positive value observed at runtime is
        // the raw D-Bus millisecond timeout (e.g. notify-send -t 2000 => 2000),
        // even though the header comment in the bindings calls it seconds.
        const timeout = Number(notification.expireTimeout);
        if (Number.isFinite(timeout)) {
            if (timeout > 0)
                return Math.round(timeout);
            if (timeout === 0)
                return 0; // freedesktop: 0 means never expire
        }
        // Negative/unspecified means the notification server decides, using
        // the SwayNC defaults (normal 10s, low 5s).
        return urgency === NotificationUrgency.Low ? lowTimeoutMs : defaultTimeoutMs;
    }

    function armTimer(notification) {
        const id = Number(notification.id);
        const key = String(id);
        if (timerState[key])
            return;
        const timeoutMs = resolveTimeoutMs(notification);
        if (timeoutMs <= 0)
            return;

        const groupKey = stableKey(notification);
        const reasons = {};
        if (centerVisible)
            reasons.center = true;
        if (LockService.locked)
            reasons.locked = true;
        if (hoveredGroups[groupKey])
            reasons.hover = true;

        const paused = Object.keys(reasons).length > 0;
        timerState[key] = {
            notification: notification,
            groupKey: groupKey,
            remaining: timeoutMs,
            deadline: paused ? 0 : Date.now() + timeoutMs,
            reasons: reasons
        };
        timerState = Object.assign({}, timerState);
        timerCount = Object.keys(timerState).length;
    }

    function removeTimer(id) {
        const key = String(id);
        if (!timerState[key])
            return;
        delete timerState[key];
        timerState = Object.assign({}, timerState);
        timerCount = Object.keys(timerState).length;
    }

    function pauseTimerForReason(id, reason) {
        const entry = timerState[String(id)];
        if (!entry || entry.reasons[reason])
            return;
        const wasPaused = Object.keys(entry.reasons).length > 0;
        if (!wasPaused && entry.deadline > 0)
            entry.remaining = Math.max(0, entry.deadline - Date.now());
        entry.reasons[reason] = true;
        entry.deadline = 0;
    }

    function resumeTimerForReason(id, reason) {
        const key = String(id);
        const entry = timerState[key];
        if (!entry || !entry.reasons[reason])
            return;
        delete entry.reasons[reason];
        if (Object.keys(entry.reasons).length > 0)
            return;
        if (entry.remaining <= 0) {
            expireTimerEntry(key);
            return;
        }
        entry.deadline = Date.now() + entry.remaining;
    }

    function pauseAll(reason) {
        for (const id of Object.keys(timerState))
            pauseTimerForReason(id, reason);
    }

    function resumeAll(reason) {
        for (const id of Object.keys(timerState))
            resumeTimerForReason(id, reason);
    }

    function pauseGroupHover(groupKey) {
        hoveredGroups[groupKey] = true;
        hoveredGroups = Object.assign({}, hoveredGroups);
        for (const id of Object.keys(timerState)) {
            const entry = timerState[id];
            if (entry && entry.groupKey === groupKey)
                pauseTimerForReason(id, "hover");
        }
    }

    function resumeGroupHover(groupKey) {
        delete hoveredGroups[groupKey];
        hoveredGroups = Object.assign({}, hoveredGroups);
        for (const id of Object.keys(timerState)) {
            const entry = timerState[id];
            if (entry && entry.groupKey === groupKey)
                resumeTimerForReason(id, "hover");
        }
    }

    // Popups disappear as a whole when the center opens, DND turns on or the
    // session locks. A HoverHandler on a destroyed delegate does not emit an
    // exit event, so stale hover reasons must be dropped explicitly.
    function clearHoverReasons() {
        hoveredGroups = {};
        for (const id of Object.keys(timerState)) {
            const entry = timerState[id];
            if (entry && entry.reasons.hover)
                resumeTimerForReason(id, "hover");
        }
    }

    function tickExpirations() {
        const now = Date.now();
        const due = [];
        for (const id of Object.keys(timerState)) {
            const entry = timerState[id];
            if (!entry)
                continue;
            if (Object.keys(entry.reasons).length === 0 && entry.deadline > 0 && now >= entry.deadline)
                due.push(id);
        }
        for (const id of due)
            expireTimerEntry(id);
    }

    function expireTimerEntry(id) {
        const key = String(id);
        const entry = timerState[key];
        if (!entry)
            return;
        const notification = entry.notification;
        // Remove the timer before expiring so the resulting closed signal is
        // the only close event and cannot re-enter this path.
        removeTimer(key);
        if (notification) {
            try {
                notification.expire();
            } catch (error) {
                console.warn("[NotificationService] failed to expire notification: " + error);
            }
        }
    }

    // ------------------------------------------------------------------
    // Center / DND / dismissal / hover API used by QML components
    // ------------------------------------------------------------------
    function requestPopupKeyboard(enabled) {
        popupReplyRequested = Boolean(enabled) && !centerVisible;
    }

    function toggleCenter() {
        if (LockService.locked)
            return;
        if (centerVisible)
            closeCenter();
        else
            openCenter();
    }

    function openCenter() {
        if (LockService.locked || centerVisible)
            return;
        centerVisible = true;
        // Popup surfaces disappear while the center owns the same records.
        popupIds = [];
        popupReplyRequested = false;
        clearHoverReasons();
        pauseAll("center");
        revision++;
    }

    function closeCenter() {
        if (!centerVisible)
            return;
        centerVisible = false;
        // Never replay popups that were absorbed or arrived while open.
        popupIds = [];
        resumeAll("center");
        revision++;
    }

    function toggleDnd() {
        setDnd(!dndEnabled);
    }

    function setDnd(enabled) {
        dndEnabled = Boolean(enabled);
        if (dndEnabled) {
            popupIds = [];
            popupReplyRequested = false;
            clearHoverReasons();
        }
        revision++;
    }

    function dismissNotification(notification) {
        if (!notification)
            return;
        removeTimer(Number(notification.id));
        notification.dismiss();
    }

    function dismissAll() {
        const current = liveNotifications.slice();
        for (const notification of current) {
            const id = Number(notification.id);
            clearRequestedIds[id] = true;
            removeTimer(id);
            notification.dismiss();
        }
        clearRequestedIds = Object.assign({}, clearRequestedIds);
        popupIds = [];
        popupReplyRequested = false;
        clearHoverReasons();
        history = [];
        revision++;
    }

    function dismissGroup(group) {
        if (!group || !group.items)
            return;
        for (const item of group.items)
            dismissNotification(item.notification);
    }

    // ------------------------------------------------------------------
    // Icon / image resolution
    // ------------------------------------------------------------------
    function normalizeSource(value) {
        const raw = String(value || "").trim();
        if (!raw.length)
            return "";
        if (raw.startsWith("file:") || raw.startsWith("image:") || raw.startsWith("qrc:")
                || raw.startsWith("http://") || raw.startsWith("https://") || raw.startsWith("data:"))
            return raw;
        if (raw.startsWith("/") || raw.startsWith("~"))
            return raw.startsWith("~") ? "file://" + raw.replace(/^~/, Quickshell.env("HOME")) : "file://" + raw;
        return raw;
    }

    function iconCandidates(notification) {
        const list = [];
        if (!notification)
            return list;
        const appIcon = String(notification.appIcon || "").trim();
        if (appIcon.length)
            list.push(appIcon);
        const desktop = String(notification.desktopEntry || "").trim();
        if (desktop.length) {
            list.push(desktop);
            const base = desktop.replace(/\.desktop$/i, "");
            if (base.length && base !== desktop)
                list.push(base);
        }
        return list;
    }

    function iconSource(notification) {
        const candidates = iconCandidates(notification);
        for (const candidate of candidates) {
            const normalized = normalizeSource(candidate);
            if (!normalized.length)
                continue;
            if (normalized.startsWith("file:") || normalized.startsWith("image:")
                    || normalized.startsWith("qrc:") || normalized.startsWith("http")
                    || normalized.startsWith("data:"))
                return normalized;
            const resolved = Quickshell.iconPath(normalized, true);
            if (resolved && String(resolved).length > 0)
                return String(resolved);
        }
        return "";
    }

    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleCenter(); }
        function open(): void { root.openCenter(); }
        function close(): void { root.closeCenter(); }
        function toggleDnd(): void { root.toggleDnd(); }
        function setDnd(enabled: bool): void { root.setDnd(enabled); }
        function dndState(): bool { return root.dndEnabled; }
        function count(): int { return root.activeCount; }
        function popupCount(): int { return root.popupGroups.length; }
        function clearAll(): void { root.dismissAll(); }
    }

    Connections {
        target: LockService
        function onLockedChanged() {
            if (LockService.locked) {
                root.closeCenter();
                root.popupIds = [];
                root.popupReplyRequested = false;
                root.clearHoverReasons();
                root.pauseAll("locked");
            } else {
                root.resumeAll("locked");
            }
            root.revision++;
        }
    }
}

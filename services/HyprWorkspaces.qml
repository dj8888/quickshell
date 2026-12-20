pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// Reactive workspace and active-window model derived from the Hyprland API.
Singleton {
    id: root

    readonly property var visibleWorkspaces: buildVisibleWorkspaces()
    readonly property var activeWindow: buildActiveWindow()
    readonly property string scratchpadWorkspaceName: "special:" + BarConfig.scratchpadName
    property var specialMonitorState: ({})
    readonly property bool specialWorkspaceActive: {
        for (const monitorName in specialMonitorState) {
            if (specialMonitorState[monitorName] === root.scratchpadWorkspaceName)
                return true;
        }
        return false;
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event)
                return;
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                const fields = String(event.data || "").split(",");
                const monitorName = (fields.length >= 3 ? fields[2] : fields[1]) || "default";
                root.applySpecialState(monitorName, fields[0] || "");
            } else if (event.name === "destroyworkspacev2") {
                const fields = String(event.data || "").split(",");
                const name = fields[1] || fields[0] || "";
                if (name.startsWith("special:")) {
                    const next = {};
                    const current = root.specialMonitorState || {};
                    for (const monitorName in current) {
                        if (current[monitorName] !== name)
                            next[monitorName] = current[monitorName];
                    }
                    root.specialMonitorState = next;
                }
            } else if (event.name === "configreloaded"
                || event.name === "monitoraddedv2"
                || event.name === "monitorremoved") {
                Qt.callLater(root.syncSpecialWorkspaceState);
            }
        }
    }

    Component.onCompleted: syncSpecialWorkspaceState()

    function applySpecialState(monitorName, workspaceName) {
        const next = {};
        const current = root.specialMonitorState || {};
        for (const key in current)
            next[key] = current[key];
        const name = String(workspaceName || "");
        if (name.startsWith("special:"))
            next[monitorName] = name;
        else
            delete next[monitorName];
        root.specialMonitorState = next;
    }

    function syncSpecialWorkspaceState() {
        const monitors = Hyprland.monitors ? Hyprland.monitors.values : [];
        const next = {};
        for (const monitor of monitors) {
            if (!monitor || !monitor.name)
                continue;
            const ipc = monitor.lastIpcObject || {};
            const special = ipc["specialWorkspace"] || {};
            const name = String(special.name || "");
            if (name.startsWith("special:"))
                next[monitor.name] = name;
        }
        root.specialMonitorState = next;
    }

    function windowClass(toplevel) {
        if (!toplevel)
            return "";
        const ipc = toplevel.lastIpcObject || {};
        let cls = ipc["class"] || ipc["initialClass"] || "";
        if (!cls && toplevel.wayland)
            cls = toplevel.wayland.appId || "";
        return cls ? String(cls) : "";
    }

    function windowTitle(toplevel) {
        return toplevel ? WindowRules.cleanTitle(toplevel.title || "") : "";
    }

    function groupWindows(toplevels) {
        const groups = [];
        const byClass = {};

        for (const toplevel of toplevels) {
            const cls = root.windowClass(toplevel);
            const key = cls !== "" ? cls : "unknown";
            let group = byClass[key];
            if (!group) {
                const info = WindowRules.appInfo(cls);
                group = {
                    class: key,
                    icon: info.icon,
                    name: info.name,
                    count: 0,
                    toplevels: []
                };
                byClass[key] = group;
                groups.push(group);
            }
            group.count += 1;
            group.toplevels.push(toplevel);
        }

        return groups;
    }

    function makeWorkspaceEntry(workspace, name, id, isSpecial, isScratchpad, toplevels) {
        return {
            key: name,
            name: name,
            id: id,
            workspace: workspace || null,
            isSpecial: isSpecial,
            isScratchpad: isScratchpad,
            label: isScratchpad ? BarConfig.scratchpadLabel : String(id),
            focused: isSpecial ? root.specialWorkspaceActive : (workspace ? workspace.focused : false),
            active: isSpecial ? root.specialWorkspaceActive : (workspace ? workspace.active : false),
            urgent: workspace ? workspace.urgent : false,
            apps: root.groupWindows(toplevels || [])
        };
    }

    function buildVisibleWorkspaces() {
        const hyprWorkspaces = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        const toplevels = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const persistentIds = BarConfig.persistentWorkspaces;
        const scratchpadName = root.scratchpadWorkspaceName;

        const byName = {};
        for (const workspace of hyprWorkspaces)
            byName[workspace.name] = workspace;

        const toplevelsByWorkspace = {};
        for (const toplevel of toplevels) {
            const name = toplevel.workspace ? toplevel.workspace.name : "";
            if (!name)
                continue;
            if (!toplevelsByWorkspace[name])
                toplevelsByWorkspace[name] = [];
            toplevelsByWorkspace[name].push(toplevel);
        }

        const entries = [];
        const persistentNames = {};

        // Persistent workspaces are always visible, even before Hyprland
        // reports them (synthetic fallback keeps the bar stable at startup).
        for (const id of persistentIds) {
            const name = String(id);
            persistentNames[name] = true;
            entries.push(root.makeWorkspaceEntry(
                byName[name] || null,
                name,
                id,
                false,
                false,
                toplevelsByWorkspace[name] || []
            ));
        }

        // Any other normal workspace only shows up while it has windows.
        const extraWorkspaces = [];
        for (const workspace of hyprWorkspaces) {
            if (workspace.name.startsWith("special:"))
                continue;
            if (persistentNames[workspace.name])
                continue;
            if ((toplevelsByWorkspace[workspace.name] || []).length === 0)
                continue;
            extraWorkspaces.push(workspace);
        }
        extraWorkspaces.sort((a, b) => (Number(a.id) || 0) - (Number(b.id) || 0));
        for (const workspace of extraWorkspaces) {
            entries.push(root.makeWorkspaceEntry(
                workspace,
                workspace.name,
                workspace.id,
                false,
                false,
                toplevelsByWorkspace[workspace.name] || []
            ));
        }

        // Scratchpad is always visible, even before it exists in Hyprland.
        entries.push(root.makeWorkspaceEntry(
            byName[scratchpadName] || null,
            scratchpadName,
            -1,
            true,
            true,
            toplevelsByWorkspace[scratchpadName] || []
        ));

        return entries;
    }

    function buildActiveWindow() {
        const toplevel = Hyprland.activeToplevel;
        if (!toplevel)
            return null;

        const cls = root.windowClass(toplevel);
        const info = WindowRules.appInfo(cls);
        const fullTitle = WindowRules.cleanTitle(toplevel.title || "");
        const maxLength = BarConfig.windowTitleMaxLength;
        const shortTitle = fullTitle.length > maxLength
            ? fullTitle.slice(0, maxLength)
            : fullTitle;

        return {
            class: cls,
            icon: info.icon,
            appName: info.name,
            title: shortTitle,
            fullTitle: fullTitle
        };
    }

    function focusWorkspace(entry) {
        if (!entry)
            return;

        if (entry.isSpecial) {
            const name = BarConfig.scratchpadName;
            if (Hyprland.usingLua) {
                const escaped = name.replace(/\\/g, "\\\\").replace(/"/g, '\\"');
                Hyprland.dispatch('hl.dsp.workspace.toggle_special("' + escaped + '")');
            } else {
                Hyprland.dispatch("togglespecialworkspace " + name);
            }
        } else if (entry.workspace) {
            entry.workspace.activate();
        } else {
            Hyprland.dispatch("workspace " + entry.name);
        }
    }

    function scrollUp() {
        Hyprland.dispatch(BarConfig.scrollUpCommand);
    }

    function scrollDown() {
        Hyprland.dispatch(BarConfig.scrollDownCommand);
    }
}

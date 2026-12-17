pragma Singleton

import Quickshell
import QtQuick

// Application icons and window-title cleanup rules, copied from waybar's
// hyprland/window + hyprland/workspaces configuration.
Singleton {
    id: root

    readonly property string fallbackIcon: "\uf2d0" // generic window

    readonly property var apps: ({
        "google-chrome": { icon: "\uf268", name: "Google Chrome" },
        "kitty": { icon: "\uf120", name: "Kitty" },
        "Spotify": { icon: "\uf1bc", name: "Spotify" },
        "firefox": { icon: "\uf269", name: "Firefox" },
        "code": { icon: "\uf121", name: "VS Code" },
        "org.pwmt.zathura": { icon: "\uf1c1", name: "Zathura" },
        "slack": { icon: "\uf198", name: "Slack" },
        "discord": { icon: "\uf392", name: "Discord" }
    })

    readonly property var titleRewrites: [
        { pattern: "(.*) - Brave", replacement: "$1" },
        { pattern: "(.*) - Chromium", replacement: "$1" },
        { pattern: "(.*) - Brave Search", replacement: "$1" },
        { pattern: "(.*) - Outlook", replacement: "$1" },
        { pattern: "(.*) Microsoft Teams", replacement: "$1" }
    ]

    function appInfo(cls) {
        const key = cls ? String(cls) : "";
        const known = root.apps[key];
        if (known)
            return known;
        return {
            icon: root.fallbackIcon,
            name: key !== "" ? key : "Window"
        };
    }

    function cleanTitle(title) {
        let result = title ? String(title) : "";
        for (const rule of root.titleRewrites)
            result = result.replace(new RegExp(rule.pattern), rule.replacement);
        return result;
    }
}

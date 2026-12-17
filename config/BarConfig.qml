pragma Singleton

import Quickshell
import QtQuick

// Layout and behavior configuration for the bar.
Singleton {
    id: root

    // Panel geometry (matches waybar config: height 30, top 4, left/right 5)
    readonly property int height: 30
    readonly property int topMargin: 4
    readonly property int sideMargin: 5

    // Left pill spacing (matches waybar #workspaces / #window padding)
    readonly property int pillPaddingLeft: 12
    readonly property int workspaceChipPadding: 8
    readonly property int workspaceChipInnerSpacing: 4
    readonly property int workspaceAppSpacing: 3
    readonly property int workspaceScratchpadGap: 8
    readonly property int windowBoundaryLeftMargin: 0
    readonly property int windowBoundaryRightMargin: 0
    readonly property int windowTitleIconGap: 4
    readonly property int windowTitlePaddingRight: 12
    readonly property int windowTitleMaxLength: 25

    // Workspace visibility
    readonly property var persistentWorkspaces: [1, 2, 3, 4, 5]
    readonly property string scratchpadName: "magic"
    readonly property string scratchpadLabel: "SP"

    // Workspace scroll actions (waybar: r-1 / r+1)
    readonly property string scrollUpCommand: "workspace r-1"
    readonly property string scrollDownCommand: "workspace r+1"

    // Hover cards
    readonly property int hoverCardGap: 6
    readonly property int hoverCardPadding: 12
    readonly property int hoverCardSpacing: 8
    readonly property int hoverCardMaxWidth: 320
}

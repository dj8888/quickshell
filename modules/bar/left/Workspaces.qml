import QtQuick
import qs.config
import qs.services

// Workspace row inside the left pill: numbered chips with inline app icons.
Row {
    id: root

    spacing: 0

    Repeater {
        model: HyprWorkspaces.visibleWorkspaces

        delegate: Row {
            id: chipRow

            required property var modelData

            spacing: 0

            Item {
                visible: chipRow.modelData.isScratchpad
                implicitWidth: visible ? BarConfig.workspaceScratchpadGap : 0
                implicitHeight: BarConfig.height
            }

            WorkspaceChip {
                workspace: chipRow.modelData
                onActivateRequested: HyprWorkspaces.focusWorkspace(chipRow.modelData)
            }
        }
    }
}

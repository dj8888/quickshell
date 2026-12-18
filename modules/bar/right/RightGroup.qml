import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

// Right-anchored group of three independent pills. Its width is bounded by
// maxWidth (the space between the centered pill and the right edge), so it
// can never push or overlap the center. The lowest-priority System sections
// hide first, then the tray, while the Power pill always remains.
Item {
    id: root

    property real maxWidth: 100000
    readonly property alias powerPillWidth: powerPill.implicitWidth
    readonly property real profileAnchorWidth: systemPill.sectionWidths.powerProfile
    readonly property real profileAnchorRightOffset: BarConfig.sideMargin
        + powerPill.implicitWidth + RightBarConfig.gutter + systemPill.paddingRight
    readonly property var fit: computeFit()

    implicitWidth: Math.min(row.implicitWidth, Math.max(0, maxWidth))
    implicitHeight: BarConfig.height
    width: implicitWidth
    height: implicitHeight
    // The session menu grows from the Power pill, so hide the complete right
    // group while it is open instead of leaving the Tray/System pills behind.
    visible: OverlayManager.mode !== "power"
    clip: true

    RowLayout {
        id: row
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: implicitWidth
        height: BarConfig.height
        spacing: RightBarConfig.gutter

        TrayPill {
            id: trayPill
            Layout.alignment: Qt.AlignVCenter
            policyVisible: root.fit.trayVisible
        }

        SystemPill {
            id: systemPill
            Layout.alignment: Qt.AlignVCenter
            hiddenSections: root.fit.hiddenSections
            policyVisible: root.fit.systemVisible
        }

        PowerPill {
            id: powerPill
            Layout.alignment: Qt.AlignVCenter
        }
    }

    function computeFit() {
        const budget = Math.max(0, Number(maxWidth) || 0);
        const gutter = RightBarConfig.gutter;
        const available = systemPill.sectionAvailable;
        const widths = systemPill.sectionWidths;
        const hideOrder = RightBarConfig.systemHideOrder;
        const trayWidth = trayPill.hasVisibleItems ? trayPill.implicitWidth : 0;
        const powerWidth = powerPill.implicitWidth;
        const systemPadding = systemPill.paddingLeft + systemPill.paddingRight;
        const systemSpacing = systemPill.spacing;
        const hidden = [];
        const orderedAvailable = hideOrder.filter(id => !!available[id]);
        // Keep the highest-priority available section (the final entry in
        // hideOrder) until the tray has also been hidden.
        const hideCandidates = orderedAvailable.slice(0, Math.max(0, orderedAvailable.length - 1));

        function systemWidth() {
            let total = 0;
            let count = 0;
            for (const id of systemPill.sectionIds) {
                if (!available[id] || hidden.indexOf(id) !== -1)
                    continue;
                total += Number(widths[id]) || 0;
                count += 1;
            }
            if (count === 0)
                return 0;
            return total + systemSpacing * (count - 1) + systemPadding;
        }
        function totalWidth(trayOn, systemOn) {
            const parts = [];
            if (trayOn && trayWidth > 0)
                parts.push(trayWidth);
            if (systemOn && systemWidth() > 0)
                parts.push(systemWidth());
            parts.push(powerWidth);
            let width = 0;
            for (const part of parts)
                width += part;
            width += gutter * Math.max(0, parts.length - 1);
            return width;
        }

        let trayVisible = trayWidth > 0;
        let systemVisible = true;

        if (totalWidth(trayVisible, systemVisible) > budget) {
            for (const id of hideCandidates) {
                hidden.push(id);
                if (totalWidth(trayVisible, systemVisible) <= budget)
                    break;
            }
        }
        if (totalWidth(trayVisible, systemVisible) > budget && trayVisible)
            trayVisible = false;
        if (totalWidth(trayVisible, systemVisible) > budget)
            systemVisible = false;

        return {
            hiddenSections: hidden,
            trayVisible: trayVisible,
            systemVisible: systemVisible && systemWidth() > 0
        };
    }
}

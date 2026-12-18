import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services

Item {
    id: root
    property int shownYear: ClockService.now.getFullYear()
    // Stored 1–12 to match QLocale.monthName and avoid zero-based month drift.
    property int shownMonth: ClockService.now.getMonth() + 1
    readonly property date today: ClockService.now
    property var calendarCells: []

    onShownYearChanged: refreshCalendarCells()
    onShownMonthChanged: refreshCalendarCells()

    focus: true
    Keys.onPressed: function(event) {
        if (event.key === Qt.Key_PageUp || event.key === Qt.Key_Left) {
            moveMonth(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Right) {
            moveMonth(1);
            event.accepted = true;
        } else if (String(event.text || "").toLowerCase() === "t") {
            goToday();
            event.accepted = true;
        }
    }

    Component.onCompleted: {
        refreshCalendarCells();
        todayButton.forceActiveFocus();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: ClockService.timeText()
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.overlayTitleSize
                font.weight: Font.DemiBold
            }
            Text {
                text: ClockService.dateText()
                color: Theme.text
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.overlayTextSize + 2
                font.weight: Font.Medium
            }
            Item { Layout.fillWidth: true }
            OverlayButton { id: todayButton; label: "Today"; fontFamily: Theme.uiFontFamily; hoverBackground: Theme.neutralHover; outlineColor: Theme.neutralBorder; onClicked: root.goToday() }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            OverlayButton { label: "‹"; controlWidth: 34; fontFamily: Theme.uiFontFamily; hoverBackground: Theme.neutralHover; outlineColor: Theme.neutralBorder; onClicked: root.moveMonth(-1) }
            Text {
                Layout.fillWidth: true
                // Formatting a date keeps the month localized in this QML runtime.
                text: Qt.locale().toString(new Date(root.shownYear, root.shownMonth - 1, 1), "MMMM yyyy")
                color: Theme.textBright
                font.family: Theme.uiFontFamily
                font.pixelSize: Theme.overlayTitleSize
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
            }
            OverlayButton { label: "›"; controlWidth: 34; fontFamily: Theme.uiFontFamily; hoverBackground: Theme.neutralHover; outlineColor: Theme.neutralBorder; onClicked: root.moveMonth(1) }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 7
            columnSpacing: 4
            Repeater {
                model: root.weekdayNames()
                Text {
                    required property string modelData
                    text: modelData
                    color: Theme.neutralTextSecondary
                    font.family: Theme.uiFontFamily
                    font.pixelSize: Theme.overlayMutedSize + 1
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }
            }
            Repeater {
                model: root.calendarCells
                Rectangle {
                    required property var modelData
                    readonly property bool sameMonth: modelData.inMonth
                    readonly property bool isToday: root.sameDay(modelData.date, root.today)
                    Layout.fillWidth: true
                    Layout.preferredHeight: 39
                    radius: 12
                    color: isToday ? Theme.overlaySelected : "transparent"
                    border.width: isToday ? 1 : 0
                    border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: modelData.date.getDate()
                        color: sameMonth ? (isToday ? Theme.textBright : Theme.text) : Theme.neutralTextSecondary
                        opacity: sameMonth ? 1 : 0.42
                        font.family: Theme.uiFontFamily
                        font.pixelSize: isToday ? Theme.overlayTextSize + 4 : Theme.overlayTextSize
                        font.weight: isToday ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }

    function moveMonth(amount) {
        // Convert the pair to a single zero-based month count, then normalize it.
        // This makes Dec → Jan and Jan → Dec explicit and avoids stale model data.
        const monthIndex = shownYear * 12 + (shownMonth - 1) + amount;
        shownYear = Math.floor(monthIndex / 12);
        shownMonth = monthIndex - shownYear * 12 + 1;
    }
    function goToday() {
        shownYear = today.getFullYear();
        shownMonth = today.getMonth() + 1;
    }
    function sameDay(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate(); }
    function weekdayNames() {
        const names = [];
        // Monday-first, matching the locale's usual calendar layout here.
        for (let i = 1; i <= 7; ++i) names.push(Qt.locale().dayName(i, Locale.ShortFormat));
        return names;
    }
    function refreshCalendarCells() {
        const year = shownYear;
        const month = shownMonth - 1;
        const first = new Date(year, month, 1);
        const leading = (first.getDay() + 6) % 7;
        const cells = [];
        for (let i = 0; i < 42; ++i) {
            const day = new Date(year, month, i - leading + 1);
            cells.push({ date: day, inMonth: day.getMonth() === month });
        }
        calendarCells = cells;
    }
}

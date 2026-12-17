pragma Singleton

import Quickshell
import qs.config

// A single local clock source shared by the center pill and future calendar.
Singleton {
    readonly property SystemClock clock: SystemClock {
        precision: CenterConfig.clockPrecision
    }

    readonly property date now: clock.date

    function timeText() {
        return Qt.locale().toString(now, CenterConfig.clockTimeFormat)
    }

    function dateText() {
        return Qt.locale().toString(now, CenterConfig.clockDateFormat)
    }
}

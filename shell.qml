import Quickshell
import qs.modules.bar
import qs.modules.overlay

ShellRoot {
    Bar { id: bar }
    OverlayHost { compactWidth: bar.centerPillWidth }
}

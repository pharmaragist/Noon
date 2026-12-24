import qs
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import QtQuick
import Quickshell
import Quickshell.Wayland

FullscreenPolkitWindow {
    id: root
    contentComponent: Component {
        WPolkitContent {}
    }
}

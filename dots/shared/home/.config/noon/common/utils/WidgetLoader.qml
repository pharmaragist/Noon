import QtQuick
import Quickshell
import qs.common

LazyLoader {
    id: root
    property bool enabled: true
    property var reloadOn

    onReloadOnChanged: if (enabled)
        reload()

    function reload() {
        active = false;
        active = true;
    }

    function debouncedReload(delay = 100) {
        debounceTimer.interval = delay;
        debounceTimer.restart();
    }

    Timer {
        id: debounceTimer
        onTriggered: reload()
    }

    component: this.data
    activeAsync: enabled && Mem.ready
}

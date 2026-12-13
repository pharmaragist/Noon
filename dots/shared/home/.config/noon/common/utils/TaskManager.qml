import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

QtObject {
    id: root
    readonly property var processes: fetcher?.data ?? []
    property bool active: true
    property int updateInterval: 3000
    readonly property int processCount: processes.length
    onUpdateIntervalChanged: if (fetcher.running && updateInterval > 0)
        fetcher.write("interval " + updateInterval + "\n")
    function refresh() {
        if (fetcher.running)
            fetcher.write("refresh\n");
    }
    function kill(pid, sig = 9) {
        if (!fetcher.running)
            return false;
        fetcher.write("kill " + pid + " " + sig + "\n");
        return true;
    }
    function terminate(pid) {
        return kill(pid, 15);
    }
    readonly property JsonStreamListener fetcher: JsonStreamListener {
        running: root.active
        command: [Paths.scripts.taskManager, "--interval", String(root.updateInterval)]
    }
}

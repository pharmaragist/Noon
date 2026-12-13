import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

QtObject {
    id: root

    readonly property var stats: fetcher?.data ?? ({})
    readonly property int updateInterval: 1000
    readonly property int diskUpdateInterval: 200000

    readonly property int gpuCount: (stats.gpus || []).length
    readonly property int diskCount: (stats.disks || []).length
    readonly property int fanCount: (stats.cpu_fans || []).length + (stats.gpus || []).filter(g => g.has_fan).length

    onUpdateIntervalChanged: if (fetcher.running && updateInterval > 0)
        fetcher.write("interval " + updateInterval + "\n")
    onDiskUpdateIntervalChanged: if (fetcher.running && diskUpdateInterval > 0)
        fetcher.write("disk " + diskUpdateInterval + "\n")

    readonly property JsonStreamListener fetcher: JsonStreamListener {
        running: true
        command: [Paths.scripts.resources, "--interval", String(root.updateInterval), "--disk-interval", String(root.diskUpdateInterval)]
    }
}

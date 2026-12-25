import qs.common
import qs.common.utils
import qs.common.widgets
import QtQuick

Scope {
    id: root
    readonly property bool deload: Globals.deload || (Mem.options.desktop.shell.deloadOnFullscreen && (Globals.topLevel?.fullscreen ?? false))

    Variants {
        model: MonitorsInfo.all
        StyledPanel {
            required property var modelData
            visible: root.deload
            screen: modelData
            fill: true
            color: Colors.colLayer0
            _layer: "Background"
            name: "deload"

            mask: Region {
                item: null
            }
            StyledText {
                anchors.centerIn: parent
                text: "Noon Is Sleeping \nPress Super + Alt + D to Wake it !"
                font: Fonts.request("main", 100)
                color: Colors.colOnLayer0
            }
        }
    }
}

import QtQuick
import qs.data
import qs.common
import qs.common.widgets

PanelRect {
    id: bg

    readonly property string side: BarData.position
    color: Colors.colBackground
    anchors.fill: parent
    enableBorders: false

    Visualizer {
        z: 0
        active: (side === "top" || side === "bottom") && Mem.options.bar.behavior.enableVisualizer
        visualizerColor: Colors.methods.transparentize(Colors.colOnLayer0, 0.5)
        _mode: "Filled"
    }
}

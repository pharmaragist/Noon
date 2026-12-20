import QtQuick
import Quickshell
import qs.data
import qs.common
import qs.common.widgets
import "./../components"

StyledPanel {
    id: bar

    readonly property bool isBottom: BarData.position === "bottom"
    readonly property int barHeight: BarData.currentInfo.appearance.size

    layerName: "blurred_layer"
    _layer: "Top"

    implicitHeight: barHeight
    exclusiveZone: barHeight
    fill: true
    anchors.top: !isBottom
    anchors.bottom: isBottom

    mask: Region {
        item: bg
    }

    blur: BlurRegion {
        item: bg
    }

    DynamicBarBg {
        id: bg
        anchors.fill: parent
        Content {
            barRoot: bar
        }
    }
}

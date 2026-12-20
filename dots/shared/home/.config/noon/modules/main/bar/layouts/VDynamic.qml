import QtQuick
import qs.data
import qs.common
import qs.common.widgets
import "./../components"

StyledPanel {
    id: bar

    readonly property string pos: BarData.position
    readonly property int barWidth: BarData.currentInfo.appearance.size

    layerName: "blurred_layer"
    _layer: "Top"

    implicitWidth: barWidth
    exclusiveZone: barWidth
    fill: true
    anchors.left: pos === "left"
    anchors.right: pos === "right"

    blur: BlurRegion {
        item: bg
    }

    mask: Region {
        item: bg
    }

    DynamicBarBg {
        id: bg
        anchors.fill: parent
        VContent {
            barRoot: bar
        }
    }
}

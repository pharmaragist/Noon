import QtQuick
import QtQuick.Layouts
import qs.data
import qs.services
import qs.common
import qs.common.utils
import qs.common.widgets
import "bg"

Scope {
    id: background

    Variants {
        model: MonitorsInfo.all

        StyledPanel {
            id: backgroundPanel
            required property var modelData
            screen: modelData
            layerName: "bg"
            name: "bg"
            _layer: "Background"
            color: "transparent"
            exclusiveZone: -1
            fill: true

            BgView {}
        }
    }
    WidgetLoader {
        active: Compositor.isNiri
        source: Qt.resolvedUrl("bg/NiriOverviewBg.qml")
    }
}

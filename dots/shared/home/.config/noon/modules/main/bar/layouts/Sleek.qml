import QtQuick
import qs.services
import qs.data
import qs.common
import qs.common.widgets
import "./../components"

StyledPanel {
    id: root

    readonly property bool isBottom: BarData.position === "bottom"

    layerName: "blurred_layer"
    _layer: "Top"

    implicitHeight: 25
    exclusiveZone: 25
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
        color: {
            if (!BatteryService.available || BatteryService.isCharging)
                return Colors.colLayer0;
            if (BatteryService.isCritical)
                return Colors.colError;
            if (BatteryService.isLow)
                return Colors.colOnError;
            return Colors.colLayer0;
        }

        PillWs {
            id: ws
            barSize: root.implicitHeight
            vertical: false
            barRoot: root
            anchors.centerIn: parent
        }
    }
}

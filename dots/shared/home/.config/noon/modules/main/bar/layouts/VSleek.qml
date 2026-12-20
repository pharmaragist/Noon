import QtQuick
import qs.services
import qs.data
import qs.common
import qs.common.widgets
import "./../components"

StyledPanel {
    id: root

    readonly property bool isRight: BarData.position === "right"

    layerName: "blurred_layer"
    _layer: "Top"

    implicitWidth: 25
    exclusiveZone: 25
    fill: true
    anchors.left: !isRight
    anchors.right: isRight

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
            if (!BatteryService.available)
                return Colors.colLayer0;
            else if (BatteryService.isLow && !BatteryService.isCharging)
                return Colors.colOnError;
            else if (BatteryService.isCritical && !BatteryService.isCharging)
                return Colors.colError;
            else
                return Colors.colLayer0;
        }

        PillWs {
            id: ws
            barSize: root.implicitWidth
            vertical: true
            barRoot: root
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Padding.massive * 2
        }
    }
}

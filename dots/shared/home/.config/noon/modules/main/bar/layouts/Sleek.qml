import QtQuick
import qs.services
import qs.common
import "./../components"

DynamicBarBg {
    id: root

    property var barRoot: null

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
        barSize: root.barRoot.barSize
        vertical: false
        barRoot: root.barRoot
        anchors.centerIn: parent
    }
}

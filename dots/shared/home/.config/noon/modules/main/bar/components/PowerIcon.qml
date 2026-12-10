import QtQuick
import Quickshell
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

MaterialShapeWrappedSymbol {
    id: root

    readonly property var mode: PowerService?.currentMode

    visible: BatteryService.available
    fill: 1
    implicitSize: 32
    text: PowerService?.icon ?? "close"

    _shape: {
        const shapes = {
            "balanced": "Clover8Leaf",
            "power-saver": "Cookie6Sided",
            "performance": "PixelCircle"
        };
        return shapes[mode] ?? "Circle";
    }

    color: {
        const cols = {
            "balanced": Colors.colLayer3,
            "power-saver": Colors.colSecondary,
            "performance": Colors.colPrimary
        };
        return cols[mode] ?? Colors.colError;
    }
    colSymbol: {
        const cols = {
            "balanced": Colors.colOnLayer3,
            "power-saver": Colors.colOnSecondary,
            "performance": Colors.colOnPrimary
        };
        return cols[mode] ?? Colors.colOnError;
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: PowerService?.switchMode()
    }
}

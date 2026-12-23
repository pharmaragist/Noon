pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.common
import qs.services

Singleton {
    readonly property int notificationPopupWidth: 420
    readonly property int toastWidth: 385
    readonly property int barElevation: Math.round(wm.gapsOut / 2)
    readonly property int frameThickness: Math.round(wm.gapsOut * frameScale)
    readonly property real frameScale: Mem.options.appearance?.frameScale ?? 0.5
    readonly property int elevationMargin: frameThickness + Padding.huge
    readonly property size clipboardSize: Qt.size(320, 490)

    readonly property QtObject sidebar: QtObject {
        readonly property real bar: 70
        readonly property real minimum: 360
        readonly property real half: Math.round(Screen.width * 0.46)
        readonly property real quarter: Math.round(Screen.width * 0.255)
        readonly property real largerQuarter: Math.round(Screen.width * 0.275)
        readonly property real threeQuarter: Math.round(Screen.width * 0.75)
        readonly property real widgetsExpanded: Math.round(Screen.width * 0.5)

        readonly property real session: 280
        readonly property real overviewExpanded: Math.round(Screen.width * 0.435)
        readonly property size shelfItemSize: Qt.size(115, 115)
        readonly property size shelfPopupSize: Qt.size(300, 200)
    }

    readonly property QtObject wm: QtObject {
        property real gapsOut: Mem.wm.gaps_out ?? 0
    }
}

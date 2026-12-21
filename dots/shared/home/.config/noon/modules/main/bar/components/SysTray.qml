import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import qs.common
import qs.common.widgets

BarGroup {
    id: root

    readonly property int iconSize: Math.floor(barSize / 2.5)
    implicitHeight: content.implicitHeight + Padding.large
    implicitWidth: content.implicitWidth + Padding.large

    GridLayout {
        id: content

        anchors.centerIn: parent
        rowSpacing: Padding.verylarge
        columnSpacing: Padding.verylarge
        rows: vertical ? -1 : 1
        columns: !vertical ? -1 : 1

        Repeater {
            model: SystemTray.items

            SysTrayItem {
                required property var modelData
                implicitSize: root.iconSize
            }
        }
    }
}

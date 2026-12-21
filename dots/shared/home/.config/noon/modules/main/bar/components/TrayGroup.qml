import QtQuick
import QtQuick.Layouts
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Quickshell
import qs.common
import qs.common.widgets
import qs.data

StyledPopup {
    id: root

    GridLayout {
        implicitHeight: 80
        implicitWidth: 80
        anchors.centerIn: parent
        columnSpacing: Padding.small
        rowSpacing: Padding.small
        columns: 2
        Repeater {
            model: SystemTray.items

            SysTrayItem {
                required property SystemTrayItem modelData

                implicitWidth: 34
                implicitHeight: 34
            }
        }
    }
}

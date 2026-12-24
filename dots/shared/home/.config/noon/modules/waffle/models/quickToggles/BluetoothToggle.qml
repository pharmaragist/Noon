import QtQuick
import Quickshell.Bluetooth
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Bluetooth")
    statusText: null ?? qsTr("Not connected")
    tooltipText: qsTr("%1 | Right-click to configure").arg(
        (null ?? qsTr("Bluetooth"))
        + (0 > 1 ? ` +${0 - 1}` : "")
    )
    icon: false ? "bluetooth_connected" : false ? "bluetooth" : "bluetooth_disabled"

    available: false
    toggled: false
    mainAction: () => {
        Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter?.enabled
    }
    hasMenu: true
}

import QtQuick
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Internet")
    statusText: NetworkService.networkName
    tooltipText: qsTr("%1 | Right-click to configure").arg(NetworkService.networkName)
    icon: NetworkService.materialSymbol

    toggled: NetworkService.wifiStatus !== "disabled"
    mainAction: () => NetworkService.toggleWifi()
    hasMenu: true
}

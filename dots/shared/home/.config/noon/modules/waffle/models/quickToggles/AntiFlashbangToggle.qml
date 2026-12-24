import QtQuick
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: HyprlandAntiFlashbangShader.enabled ? (HyprlandAntiFlashbangShader.weak ? qsTr("Anti-flash: Weak") : qsTr("Anti-flash: Strong")) : qsTr("Anti-flashbang")
    tooltipText: `${qsTr("Anti-flashbang")}: ${HyprlandAntiFlashbangShader.enabled ? (HyprlandAntiFlashbangShader.weak ? qsTr("Weak") : qsTr("Strong")) : qsTr("Off")}`
    icon: HyprlandAntiFlashbangShader.enabled ? (!HyprlandAntiFlashbangShader.weak ? "flash_off" : "sunny_snowing") : "flash_on"
    toggled: HyprlandAntiFlashbangShader.enabled

    mainAction: () => {
        HyprlandAntiFlashbangShader.cycle()
    }
    hasMenu: true
}

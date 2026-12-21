import QtQuick
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services

QuickToggleButton {
    id: root
    toggled: Mem.states.services.nightLight.ringLightMode
    buttonIcon: "wb_incandescent"
    buttonName: toggled ? "Bright" : "Normal"
    onClicked: Mem.states.services.nightLight.ringLightMode = !Mem.states.services.nightLight.ringLightMode;
}

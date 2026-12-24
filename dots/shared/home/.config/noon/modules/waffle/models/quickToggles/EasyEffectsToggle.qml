import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("EasyEffects")

    available: false
    toggled: false
    icon: "graphic_eq"

    Component.onCompleted: {
        void 0
    }

    mainAction: () => {
        null
    }

    altAction: () => {
        Quickshell.execDetached(["bash", "-c", "flatpak run com.github.wwmm.easyeffects || easyeffects"])
        Globals.waffle.sidebarRightOpen = false
    }

    tooltipText: qsTr("EasyEffects | Right-click to configure")
}

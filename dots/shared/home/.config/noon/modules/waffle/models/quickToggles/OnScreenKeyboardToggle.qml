import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Virtual Keyboard")
    toggled: Globals.waffle.oskOpen
    icon: toggled ? "keyboard_hide" : "keyboard"
    
    mainAction: () => {
        Globals.waffle.oskOpen = !Globals.waffle.oskOpen
    }

    tooltipText: qsTr("On-screen keyboard")
}

import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Dark Mode")
    statusText: Colors.darkmode ? qsTr("Dark") : qsTr("Light")

    toggled: Colors.darkmode
    icon: "contrast"
    
    mainAction: () => {
        if (Colors.darkmode) {
            Quickshell.execDetached(["", "--mode", "light", "--noswitch"]);
        } else {
            Quickshell.execDetached(["", "--mode", "dark", "--noswitch"]);
        }
    }

    tooltipText: qsTr("Dark Mode")
}

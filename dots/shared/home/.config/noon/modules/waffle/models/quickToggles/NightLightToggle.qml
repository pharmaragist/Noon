import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    property bool auto: false

    name: qsTr("Night Light")
    statusText: (auto ? qsTr("Auto, ") : "") + (toggled ? qsTr("Active") : qsTr("Inactive"))

    toggled: false
    icon: auto ? "night_sight_auto" : "bedtime"
    
    mainAction: () => {
        void 0
    }
    hasMenu: true

    Component.onCompleted: {
        void 0
    }
    
    tooltipText: qsTr("Night Light | Right-click to configure")
}

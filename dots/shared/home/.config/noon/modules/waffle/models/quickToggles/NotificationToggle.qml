import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Notifications")
    statusText: toggled ? qsTr("Show") : qsTr("Silent")
    toggled: !Notifications.silent
    icon: toggled ? "notifications_active" : "notifications_paused"

    mainAction: () => {
        Notifications.silent = !Notifications.silent;
    }

    tooltipText: qsTr("Show notifications")
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.common
import qs.common.functions
import qs.modules.waffle.looks
import qs.modules.waffle.actionCenter

ActionCenterToggle {
    id: root

    name: NetworkService.ethernet ? qsTr("Network") : NetworkService.networkName


}

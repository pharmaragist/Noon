import QtQuick
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Audio output")
    statusText: toggled ? qsTr("Unmuted") : qsTr("Muted")
    tooltipText: qsTr("Audio output | Right-click for volume mixer & device selector")
    toggled: !AudioService.sink?.audio?.muted
    icon: AudioService.sink?.audio?.muted ? "volume_off" : "volume_up"
    mainAction: () => {
        AudioService.toggleMute()
    }
    hasMenu: true
}

import QtQuick
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets

QuickToggleModel {
    name: qsTr("Audio input")
    statusText: toggled ? qsTr("Enabled") : qsTr("Muted")
    toggled: !AudioService.source?.audio?.muted
    icon: AudioService.source?.audio?.muted ? "mic_off" : "mic"
    mainAction: () => {
        AudioService.toggleMicMute()
    }
    hasMenu: true

    tooltipText: qsTr("Audio input | Right-click for volume mixer & device selector")
}

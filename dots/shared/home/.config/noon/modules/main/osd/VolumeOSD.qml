import QtQuick
import Quickshell
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.services

Scope {
    id: root

    property bool showOsdValues: false
    property bool userInteracting: false
    property string protectionMessage: ""
    property var focusedScreen: MonitorsInfo.focused

    Binding {
        target: Globals.main
        property: "showOsdValues"
        value: root.showOsdValues
    }

    function triggerOsd() {
        root.showOsdValues = true;
        if (!userInteracting)
            osdTimeout.restart();
    }

    Timer {
        id: osdTimeout

        interval: Mem.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            if (!userInteracting) {
                root.showOsdValues = false;
                root.protectionMessage = "";
            } else {
                restart();
            }
        }
    }

    Connections {
        target: BrightnessService
        function onBrightnessChanged() {
            root.showOsdValues = false;
        }
    }

    Connections {
        target: AudioService.sink?.audio ?? null
        function onVolumeChanged() {
            if (AudioService.ready)
                root.triggerOsd();
        }
        function onMutedChanged() {
            if (AudioService.ready)
                root.triggerOsd();
        }
    }

    Connections {
        target: AudioService
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.triggerOsd();
        }
    }

    OsdValueIndicator {
        id: osdIndicator

        active: showOsdValues && Globals.main.canNotify
        value: AudioService.sink?.audio.volume ?? 0
        icon: AudioService.sink?.audio.muted ? "volume_off" : "volume_up"
        targetScreen: root.focusedScreen
        volumeMode: true
        onInteractionStarted: {
            root.userInteracting = true;
            osdTimeout.stop();
        }
        onInteractionEnded: {
            root.userInteracting = false;
            if (root.showOsdValues)
                osdTimeout.restart();
        }
        onValueModified: newValue => {
            if (AudioService.sink?.audio)
                AudioService.sink.audio.volume = newValue;
        }
    }

    NpcHandler {
        target: "osdVolume"
        function trigger() {
            root.triggerOsd();
        }
        function hide() {
            root.showOsdValues = false;
        }
        function toggle() {
            root.showOsdValues = !root.showOsdValues;
        }
    }
}

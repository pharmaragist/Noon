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
    property var focusedScreen: MonitorsInfo.focused[0]
    property var brightnessMonitor: BrightnessService.getMonitorForScreen(focusedScreen)

    function triggerOsd() {
        showOsdValues = true;
        if (!userInteracting)
            osdTimeout.restart();
    }

    function restartTimeoutIfNotInteracting() {
        if (!userInteracting && showOsdValues)
            osdTimeout.restart();
    }

    Binding {
        target: Globals.main
        property: "showOsdValues"
        value: showOsdValues
    }

    Timer {
        id: osdTimeout

        interval: Mem.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            if (!userInteracting)
                root.showOsdValues = false;
            else
                restart();
        }
    }

    Connections {
        target: BrightnessService
        function onBrightnessChanged() {
            if (!root.brightnessMonitor.ready)
                return;
            root.triggerOsd();
        }
    }

    OsdValueIndicator {
        id: osdIndicator

        active: showOsdValues && Globals.main.canNotify
        value: root.brightnessMonitor?.brightness ?? 50
        icon: "routine"
        targetScreen: root.focusedScreen
        onInteractionStarted: {
            root.userInteracting = true;
            osdTimeout.stop();
        }
        onInteractionEnded: {
            root.userInteracting = false;
            root.restartTimeoutIfNotInteracting();
        }
    }

    NpcHandler {
        target: "osdBrightness"
        function trigger() {
            root.triggerOsd();
        }
        function hide() {
            showOsdValues = false;
        }
        function toggle() {
            showOsdValues = !showOsdValues;
        }
    }
}

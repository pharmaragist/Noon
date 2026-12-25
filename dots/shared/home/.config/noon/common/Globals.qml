pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

import qs.common.utils
import qs.common.widgets
import qs.services

Singleton {
    id: root

    property bool deload: false
    property real clockAspect: 0
    readonly property bool superHeld: false // superHeldShortcut.pressed

    readonly property var dbus: DBusService
    readonly property var topLevel: ToplevelManager.activeToplevel
    readonly property var exclusions: Exclusions

    readonly property QtObject common: QtObject {
        readonly property QtObject toasts: QtObject {
            property var data: []
        }
        readonly property QtObject states: QtObject {
            property var panelData: ({})
        }
    }

    readonly property QtObject main: QtObject {
        property var sidebar
        property var sidebarTempItem
        property var lock

        property bool editMode: false
        property bool locked: false
        property bool exposeView: false
        property bool showKeyboardOL: false
        property bool showOsdValues: false
        property bool showScreenshot: false
        property bool canNotify: sidebar ? (sidebar.hoverMode ?? true) : true

        property QtObject beam: QtObject {
            property bool pinned: false
            property bool show: false
            property string reason: "default"
            property var payload: null
        }

        property QtObject pie: QtObject {
            property bool show: false
            property bool showSettings: false
            property string menuId: "default"
            property int overrideX: -1
            property int overrideY: -1
            property bool holdMode: false
            property int releaseSeq: 0
        }

        property QtObject dmenu: QtObject {
            property var items
            property var action
        }

        property QtObject dialogs: QtObject {
            property string current: ""
        }
    }

    readonly property QtObject waffle: QtObject {
        property bool barOpen: true
        property bool searchOpen: false
        property bool sidebarLeftOpen: false
        property bool sidebarRightOpen: false
        property bool overviewOpen: false
        property bool sessionOpen: false
        property bool osdVolumeOpen: false
        property bool osdBrightnessOpen: false
        property bool screenLocked: false
        property bool superReleaseMightTrigger: false
    }

    readonly property QtObject nobuntu: QtObject {
        property QtObject db: QtObject {
            property bool show: false
        }

        property QtObject clipboard: QtObject {
            property bool show: false
        }

        property QtObject overview: QtObject {
            property bool show: false
        }

        property QtObject notifs: QtObject {
            property bool show: false
        }
    }

    Component.onCompleted: {
        NightLightService.apply();
        if (!!Mem.ready) {
            NoonUtils.playSound("device-added");
            TimerService.reload();
            ClipboardService.refresh();
            EqService.init();
            QuickshellSettings.watchFiles = Mem.options.desktop?.behavior?.watchChanges ?? false;
            // FirstRunService.init(false);
        }
    }

    // CustomShortcut {
    //     id: superHeldShortcut
    //     enabled: false
    //     name: "superHeld"
    // }

    Connections {
        target: Quickshell
        function onReloadFailed(error) {
            let lines = error.split('\n');
            let lastLine = lines[lines.length - 1];
            NoonUtils.toast({
                id: 0,
                content: lastLine,
                status: "error",
                title: "Quickshell"
            });
        }
    }
}

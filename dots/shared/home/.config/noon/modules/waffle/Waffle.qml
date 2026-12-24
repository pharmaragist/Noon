import QtQuick
import Quickshell
import qs.common
import qs.common.utils

import "bar"
import "startMenu"
import "actionCenter"
import "notificationCenter"
import "notificationPopup"
import "onScreenDisplay"
import "taskView"
import "sessionScreen"

Scope {
    id: root

    readonly property var panelKeys: ["searchOpen", "sidebarLeftOpen", "sidebarRightOpen", "overviewOpen", "sessionOpen"]
    property bool _switching: false

    function openOnly(key: string): void {
        if (_switching)
            return;
        _switching = true;
        for (const k of panelKeys) {
            if (k !== key && Globals.waffle[k])
                Globals.waffle[k] = false;
        }
        _switching = false;
    }

    function closeAll(): void {
        _switching = true;
        for (const k of panelKeys)
            Globals.waffle[k] = false;
        _switching = false;
    }

    Connections {
        target: Globals.waffle
        function onSearchOpenChanged() {
            if (Globals.waffle.searchOpen)
                root.openOnly("searchOpen");
        }
        function onSidebarLeftOpenChanged() {
            if (Globals.waffle.sidebarLeftOpen)
                root.openOnly("sidebarLeftOpen");
        }
        function onSidebarRightOpenChanged() {
            if (Globals.waffle.sidebarRightOpen)
                root.openOnly("sidebarRightOpen");
        }
        function onOverviewOpenChanged() {
            if (Globals.waffle.overviewOpen)
                root.openOnly("overviewOpen");
        }
        function onSessionOpenChanged() {
            if (Globals.waffle.sessionOpen)
                root.openOnly("sessionOpen");
        }
    }

    WidgetLoader {
        source: Qt.resolvedUrl("bar/WaffleBar.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("startMenu/WaffleStartMenu.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("actionCenter/WaffleActionCenter.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("notificationCenter/WaffleNotificationCenter.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("notificationPopup/WaffleNotificationPopup.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("onScreenDisplay/WaffleOSD.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("taskView/WaffleTaskView.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("sessionScreen/WaffleSessionScreen.qml")
    }

    NpcHandler {
        target: "waffle"

        function toggle_bar(): void {
            Globals.waffle.barOpen = !Globals.waffle.barOpen;
        }
        function open_bar(): void {
            Globals.waffle.barOpen = true;
        }
        function close_bar(): void {
            Globals.waffle.barOpen = false;
        }

        function toggle_start(): void {
            Globals.waffle.searchOpen = !Globals.waffle.searchOpen;
        }
        function open_start(): void {
            Globals.waffle.searchOpen = true;
        }
        function close_start(): void {
            Globals.waffle.searchOpen = false;
        }

        function toggle_action_center(): void {
            Globals.waffle.sidebarLeftOpen = !Globals.waffle.sidebarLeftOpen;
        }
        function open_action_center(): void {
            Globals.waffle.sidebarLeftOpen = true;
        }
        function close_action_center(): void {
            Globals.waffle.sidebarLeftOpen = false;
        }

        function toggle_notifs(): void {
            Globals.waffle.sidebarRightOpen = !Globals.waffle.sidebarRightOpen;
        }
        function open_notifs(): void {
            Globals.waffle.sidebarRightOpen = true;
        }
        function close_notifs(): void {
            Globals.waffle.sidebarRightOpen = false;
        }

        function toggle_task_view(): void {
            Globals.waffle.overviewOpen = !Globals.waffle.overviewOpen;
        }
        function open_task_view(): void {
            Globals.waffle.overviewOpen = true;
        }
        function close_task_view(): void {
            Globals.waffle.overviewOpen = false;
        }

        function toggle_session(): void {
            Globals.waffle.sessionOpen = !Globals.waffle.sessionOpen;
        }
        function open_session(): void {
            Globals.waffle.sessionOpen = true;
        }
        function close_session(): void {
            Globals.waffle.sessionOpen = false;
        }

        function trigger_osd(): void {
            Globals.waffle.osdVolumeOpen = true;
        }
        function trigger_brightness_osd(): void {
            Globals.waffle.osdBrightnessOpen = true;
        }

        function close_all(): void {
            root.closeAll();
        }
    }
}

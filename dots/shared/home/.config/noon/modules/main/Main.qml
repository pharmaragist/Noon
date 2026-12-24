import QtQuick
import qs.services
import qs.data
import qs.common
import qs.common.utils

import "bar"
import "beam"
import "lock"
import "notifications"
import "osd"
import "sidebar"
import "desktop"
import "clipboard"

Scope {
    id: root

    readonly property bool locked: Globals.main?.locked ?? false
    readonly property bool unlocked: !locked
    readonly property bool active: unlocked && !(Globals.main?.sidebar?.immersed ?? false)
    readonly property bool osdActive: active && Mem.options.osd.enabled
    readonly property bool notifsAllowed: Mem.options.desktop.popups?.notifications !== "Disabled" && (Globals.main?.canNotify ?? false)

    WidgetLoader {
        enabled: root.unlocked
        source: Qt.resolvedUrl("NIPC.qml")
    }

    WidgetLoader {
        enabled: root.unlocked
        source: Qt.resolvedUrl("desktop/Desktop.qml")
    }

    WidgetLoader {
        enabled: root.unlocked
        source: Qt.resolvedUrl("sidebar/Sidebar.qml")
    }

    WidgetLoader {
        enabled: root.unlocked
        source: Qt.resolvedUrl("bar/Bar.qml")
    }

    WidgetLoader {
        enabled: root.active && !Mem.options.sidebar.content.history && (Globals.main?.clipboard?.mode?.length ?? 0) > 0
        source: Qt.resolvedUrl("clipboard/ClipboardPanel.qml")
    }

    WidgetLoader {
        enabled: root.active
        reloadOn: Mem.options.beam.behavior.topMode
        source: Qt.resolvedUrl("beam/Beam.qml")
    }

    WidgetLoader {
        enabled: root.active && root.notifsAllowed
        source: Qt.resolvedUrl("notifications/NotificationPopup.qml")
    }

    WidgetLoader {
        enabled: root.locked
        source: Qt.resolvedUrl("lock/Lock.qml")
    }

    WidgetLoader {
        enabled: root.osdActive
        source: Qt.resolvedUrl("osd/VolumeOSD.qml")
    }

    WidgetLoader {
        enabled: root.osdActive
        source: Qt.resolvedUrl("osd/BrightnessOSD.qml")
    }

    WidgetLoader {
        enabled: Mem.buddy.options.enabled
        source: Qt.resolvedUrl("osd/BuddyOSD.qml")
    }
}

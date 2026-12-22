import QtQuick
import qs.services
import qs.data
import qs.common
import qs.common.utils

import "bar"
import "beam"
import "lock"
import "notificationPopup"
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
        NIPC {}
    }

    WidgetLoader {
        enabled: root.unlocked
        Desktop {}
    }

    WidgetLoader {
        enabled: root.unlocked
        Sidebar {}
    }

    WidgetLoader {
        enabled: root.unlocked
        Bar {}
    }

    WidgetLoader {
        enabled: root.active && !Mem.options.sidebar.content.history && (Globals.main?.clipboard?.mode?.length ?? 0) > 0
        ClipboardPanel {}
    }

    WidgetLoader {
        enabled: root.active
        reloadOn: Mem.options.beam.behavior.topMode
        Beam {}
    }

    WidgetLoader {
        enabled: root.active && root.notifsAllowed
        NotificationPopup {}
    }

    WidgetLoader {
        enabled: root.locked
        Lock {}
    }

    WidgetLoader {
        enabled: root.osdActive
        VolumeOSD {}
    }

    WidgetLoader {
        enabled: root.osdActive
        BrightnessOSD {}
    }

    WidgetLoader {
        BuddyOSD {}
    }
//
//     WidgetLoader {
//         VoiceOSD {}
//     }
}

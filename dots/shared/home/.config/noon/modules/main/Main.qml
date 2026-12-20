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
    readonly property bool immersed: Globals.main?.sidebar?.immersed ?? false
    NIPC {}
    Desktop {}

    WidgetLoader {
        reloadOn: BarData.position
        Sidebar {}
    }

    WidgetLoader {
        enabled: !root.immersed
        reloadOn: BarData.position
        Bar {}
    }

    WidgetLoader {
        // enabled: !root.immersed && !Mem.options.sidebar.content.history && Globals.main.clipboard.mode.length > 0
        ClipboardPanel {}
    }

    WidgetLoader {
        enabled: !root.immersed
        reloadOn: Mem.options.beam.behavior.topMode
        Beam {}
    }

    WidgetLoader {
        enabled: !root.immersed && !(Globals?.topLevel?.fullscreen ?? false) && Notifications.popupAppNameList.length > 0 && Globals.main.canNotify && Mem.options.desktop.popups?.notifications !== "Disabled"
        NotificationPopup {}
    }

    WidgetLoader {
        enabled: Globals.main.locked
        Lock {}
    }

    WidgetLoader {
        enabled: !root.immersed && Mem.options.osd.enabled
        VolumeOSD {}
    }

    WidgetLoader {
        enabled: !root.immersed && Mem.options.osd.enabled
        BrightnessOSD {}
    }
}

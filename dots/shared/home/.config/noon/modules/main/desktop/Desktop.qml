import QtQuick
import qs.services

import qs.data
import qs.common
import qs.common.utils

import "widgets"
import "icons"
import "toasts"
import "border"

Scope {
    id: root

    WidgetLoader {
        reloadOn: BarData.position
        Border {}
    }

    WidgetLoader {
        enabled: Mem.options.desktop?.screenCorners !== "Disabled"
        ScreenCorners {}
    }

    WidgetLoader {
        enabled: Mem.options.desktop.icons.enabled
        DesktopIcons {}
    }

    WidgetLoader {
        enabled: Mem.options.desktop.toasts.enabled
        Toasts {}
    }
}

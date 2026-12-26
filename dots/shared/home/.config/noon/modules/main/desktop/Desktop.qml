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
        source: Qt.resolvedUrl("border/Border.qml")
    }

    WidgetLoader {
        enabled: Mem.options.desktop?.appearance?.screenCorners !== "Disabled"
        source: Qt.resolvedUrl("widgets/ScreenCorners.qml")
    }

    WidgetLoader {
        enabled: Mem.options.desktop.icons.enabled
        source: Qt.resolvedUrl("icons/DesktopIcons.qml")
    }

    WidgetLoader {
        enabled: Mem.options.desktop.toasts.enabled
        source: Qt.resolvedUrl("toasts/Toasts.qml")
    }
}

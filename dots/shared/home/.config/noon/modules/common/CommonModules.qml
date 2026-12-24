import QtQuick
import qs.common
import qs.services
import qs.common.utils

import "bg"

Scope {
    id: root

    WidgetLoader {
        source: Qt.resolvedUrl("bg/Bg.qml")
    }
    WidgetLoader {
        enabled: ScreenShotService.isSelecting
        source: Qt.resolvedUrl("WShotOverlay.qml")
    }
}

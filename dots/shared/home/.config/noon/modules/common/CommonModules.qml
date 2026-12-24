import QtQuick

import "bg"

import qs.common
import qs.services
import qs.common.utils

Scope {
    id: root

    WidgetLoader {
        Bg {}
    }
    WidgetLoader {
        enabled: ScreenShotService.isSelecting
        WShotOverlay {}
    }

}

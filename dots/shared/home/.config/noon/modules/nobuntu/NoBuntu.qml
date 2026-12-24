import QtQuick
import Quickshell
import qs.services
import qs.common
import qs.common.utils
import qs.modules.main
import qs.modules.main.sidebar
import qs.modules.main.osd
import "bar"
import "dock"
import "notifs"
import "db"

Scope {
    WidgetLoader {
        source: Qt.resolvedUrl("bar/GBar.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("dock/GDock.qml")
    }
    WidgetLoader {
        source: Qt.resolvedUrl("../main/sidebar/Sidebar.qml")
    }
    WidgetLoader {
        enabled: Mem.options.osd.enabled
        source: Qt.resolvedUrl("../main/osd/OSDs.qml")
    }
    WidgetLoader {
        enabled: Globals.nobuntu.db.show
        source: Qt.resolvedUrl("db/DB.qml")
    }
    WidgetLoader {
        enabled: Globals.nobuntu.notifs.show
        source: Qt.resolvedUrl("notifs/GNotifs.qml")
    }
    GIPC {}
}

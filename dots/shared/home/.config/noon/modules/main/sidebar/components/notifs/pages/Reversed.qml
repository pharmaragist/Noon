import QtQuick
import QtQuick.Layouts
import "../widgets"
import qs.common
import qs.common.widgets

ColumnLayout {
    anchors.fill: parent
    anchors.margins: Padding.huge
    spacing: Padding.normal

    StyledLoader {
        Layout.fillHeight: true
        Layout.fillWidth: true
        source: Qt.resolvedUrl("../notifications/NotificationList.qml")
    }

    SlidersGroup {}
    MainQuickToggles {
        id: mainQuickToggles
    }

    QuickToggleStrip {
        excludeItems: mainQuickToggles.toggleNames
    }
}

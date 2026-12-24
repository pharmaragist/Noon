import QtQuick
import QtQuick.Layouts
import ".."
import qs.common
import qs.common.widgets

ColumnLayout {
    anchors.fill: parent
    anchors.margins: Padding.huge
    spacing: Padding.normal

    UpperWidgetGroup {}

    StyledLoader {
        Layout.fillHeight: true
        Layout.fillWidth: true
        source: Qt.resolvedUrl("../notifications/NotificationList.qml")
    }
}

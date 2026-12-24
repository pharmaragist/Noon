import QtQuick
import QtQuick.Layouts
import qs.common
import "widgets"

Item {
    id: root

    property var panelWindow

    implicitHeight: contentLayout.implicitHeight + Padding.large
    Layout.fillWidth: true

    ColumnLayout {
        id: contentLayout

        spacing: Padding.normal

        anchors {
            fill: parent
            bottomMargin: Padding.large
            topMargin: Padding.normal
        }

        DateUptime {}

        SlidersGroup {}

        MainQuickToggles {
            id: mainQuickToggles
        }

        QuickToggleStrip {
            excludeItems: mainQuickToggles.toggleNames
        }
    }
}

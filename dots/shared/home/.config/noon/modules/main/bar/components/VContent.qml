import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import "./../components"

Item {
    id: root
    required property var barRoot
    readonly property var opts: Mem.options.bar.layout.vertical.map

    anchors {
        fill: parent
        topMargin: Padding.huge
        bottomMargin: Padding.huge
    }

    CLayout {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }

        spacing: opts.spacing
        BarModulesFactory {
            panel: barRoot
            vertical: true
            model: opts.topArea
            side: "top"

        }
    }

    CLayout {
        anchors {
            verticalCenter: parent.verticalCenter
            left: parent.left
            right: parent.right
        }
        spacing: opts.spacing
        BarModulesFactory {
            panel: barRoot
            vertical: true
            model: opts.centerArea
            side: "center"

        }
    }
    CLayout {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
        }

        spacing: opts.spacing
        BarModulesFactory {
            panel: barRoot
            vertical: true
            model: opts.bottomArea
            side: "bottom"
        }
    }
}

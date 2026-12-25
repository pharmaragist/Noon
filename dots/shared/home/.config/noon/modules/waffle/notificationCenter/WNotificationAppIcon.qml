import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.modules.waffle.looks

Item {
    id: root

    property string icon: ""
    property real implicitSize: 16
    readonly property string fallbackSource: `${Looks.iconsPath}/apps.svg`

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    IconImage {
        id: img
        anchors.fill: parent
        implicitSize: root.implicitSize
        source: root.icon ? (NoonUtils.iconPath(root.icon) || root.fallbackSource) : root.fallbackSource
    }

    Loader {
        anchors.fill: img
        active: !root.icon
        sourceComponent: ColorOverlay {
            anchors.fill: img
            source: img
            color: Looks.colors.fg
        }
    }
}

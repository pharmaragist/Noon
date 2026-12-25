import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell.Widgets
import qs.services
import qs.common

Item {
    id: root

    required property string iconName
    property bool separateLightDark: false
    property bool tryCustomIcon: true
    property real implicitSize: 26
    property color color: Looks.colors.fg
    property bool animated: false
    property bool isMask: false
    property bool roundToIconSize: false
    property bool smooth: true
    property bool selected: false
    property bool active: false
    property string fallback: iconName
    property bool useFallback: false
    property string source: (root.tryCustomIcon && !root.useFallback) ? root.customSource : root.fallbackSource

    readonly property string customSource: `${Looks.iconsPath}/${root.iconName}${!root.separateLightDark ? "" : Looks.dark ? "-dark" : "-light"}.svg`
    readonly property string fallbackSource: {
        if (!root.fallback)
            return "";
        return root.fallback.startsWith("/") ? "file://" + root.fallback : (NoonUtils.iconPath(root.fallback) ?? "");
    }

    onIconNameChanged: useFallback = false
    onTryCustomIconChanged: useFallback = false

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    IconImage {
        id: img
        anchors.fill: parent
        implicitSize: root.implicitSize
        smooth: root.smooth
        source: root.source
        visible: !root.isMask
        onStatusChanged: {
            if (status === Image.Error && root.tryCustomIcon && !root.useFallback)
                root.useFallback = true;
        }
    }

    Loader {
        anchors.fill: img
        active: root.isMask
        sourceComponent: ColorOverlay {
            anchors.fill: img
            source: img
            color: root.color
        }
    }
}

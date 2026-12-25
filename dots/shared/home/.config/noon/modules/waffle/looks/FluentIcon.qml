import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell.Widgets
import qs.common
import qs.modules.waffle.looks

Item {
    id: root

    required property string icon
    property bool filled: false
    property bool isMask: true
    property alias monochrome: root.isMask
    property bool animated: true
    property bool roundToIconSize: false
    property bool smooth: true
    property bool selected: false
    property bool active: false
    property color color: Looks.colors.fg
    property string fallback: icon
    property bool useFallback: false
    property string source: !root.useFallback ? root.primarySource : root.fallbackSource
    // Should be 16, but it appears the icons have some padding,
    // Unlike the Windows-only Segoe UI icons, the open source FluentUI ones are hella small
    property int implicitSize: 20

    readonly property string primarySource: icon === "" ? "" : `${Looks.iconsPath}/${root.icon}${filled ? "-filled" : ""}.svg`
    readonly property string fallbackSource: {
        if (!root.fallback)
            return "";
        return root.fallback.startsWith("/") ? "file://" + root.fallback : (NoonUtils.iconPath(root.fallback) ?? "");
    }

    onIconChanged: useFallback = false
    onFilledChanged: useFallback = false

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
            if (status === Image.Error && !root.useFallback && root.fallbackSource)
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

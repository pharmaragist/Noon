import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets

BarGroup {
    id: root
    readonly property var activeWindow: MonitorsInfo?.topLevel ?? null
    implicitWidth: root.cap(title.implicitWidth, _sizes.large)
    clip: false
    enableAnimations: false
    StyledText {
        id: title
        anchors.fill: parent
        truncate: true
        leftPadding: Padding.large
        rightPadding: Padding.large
        font: Fonts.request("mono", "normal")
        color: Colors.m3.m3onSurfaceVariant
        text: root.activeWindow?.activated ? activeWindow?.title : ""
    }
}

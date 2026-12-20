import QtQuick
import qs.common
import qs.common.widgets
import qs.services

BarGroup {
    id: root
    implicitWidth: root.cap(title.implicitWidth, _sizes.huge)
    clip: false
    enableAnimations: false
    StyledText {
        id: title
        anchors.fill: parent
        truncate: true
        leftPadding: Padding.large
        rightPadding: Padding.large
        font: Fonts.request("banner", "normal")
        color: Colors.m3.m3onSurfaceVariant
        text: AppSearch.getFriendlyAppId(MonitorsInfo?.topLevel.appId ?? "") || ""
    }
}

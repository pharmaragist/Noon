import QtQuick
import qs.common
import qs.common.widgets
import qs.services

BarGroup {
    id: root
    implicitHeight: root.cap(nameText.contentWidth + Padding.large, _sizes.huge)
    clip: false
    enableAnimations: false

    StyledText {
        id: nameText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: AppSearch.getFriendlyAppId(MonitorsInfo?.topLevel?.appId ?? "") || ""
        color: Colors.colOnLayer1
        elide: Text.ElideRight
        maximumLineCount: 1
        rotation: -90
        font: Fonts.request("banner", "small")
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs
import qs.services
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.modules.waffle.looks

StyledImage {
    id: avatar
    Layout.alignment: Qt.AlignTop
    sourceSize: Qt.size(32, 32)
    source: ""

    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: avatar.height
            height: avatar.height
            radius: width / 2
        }
    }
}

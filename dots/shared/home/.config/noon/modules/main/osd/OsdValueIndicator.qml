import QtQuick
import qs.common
import qs.common.widgets
import qs.services

BlobPanel {
    id: root

    property real value: 0
    property string icon: ""
    property bool volumeMode: false
    property bool bottomMode: Mem.options.osd?.bottomMode ?? false

    signal valueModified(real newValue)
    signal interactionStarted
    signal interactionEnded

    side: bottomMode ? "bottom" : (volumeMode ? "right" : "left")
    length: 208
    depth: 34
    dismissOnOutside: false
    lazy: true
    onHoveredChanged: hovered ? interactionStarted() : interactionEnded()

    Item {
        anchors.fill: parent

        StyledRect {
            anchors.centerIn: parent
            width: root.horiz ? 180 : 14
            height: root.horiz ? 14 : 180
            radius: Rounding.tiny
            clip: true
            color: Colors.colBackground

            StyledRect {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                width: root.horiz ? Math.max(0, Math.min(1, root.value) * parent.width - 1) : parent.width
                height: root.horiz ? parent.height : Math.max(0, Math.min(1, root.value) * parent.height - 1)
                color: Colors.colOnLayer0
                radius: Rounding.tiny
            }
        }
    }
}

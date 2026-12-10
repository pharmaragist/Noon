import QtQuick
import Quickshell
import qs.common

Item {
    id: root

    property bool reveal
    property bool vertical: false
    default property Item revealChild

    clip: true
    implicitWidth: vertical ? (revealChild ? revealChild.implicitWidth : 0) : (reveal ? (revealChild ? revealChild.implicitWidth : 0) : 0)
    implicitHeight: !vertical ? (revealChild ? revealChild.implicitHeight : 0) : (reveal ? (revealChild ? revealChild.implicitHeight : 0) : 0)
    visible: reveal || (width > 0 && height > 0)
    onRevealChildChanged: if (revealChild) {
        revealChild.parent = root;
        revealChild.anchors.fill = root;
    }

    Behavior on implicitWidth {
        enabled: !vertical

        Anim {}
    }

    Behavior on implicitHeight {
        enabled: vertical

        Anim {}
    }
}

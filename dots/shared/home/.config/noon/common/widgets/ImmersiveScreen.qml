import QtQuick
import Quickshell
import qs.common
import qs.data

SidebarItemContainer {
    id: root

    RippleButtonWithIcon {
        z: 99999
        implicitSize: 60
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Padding.silly
        materialIcon: "logout"
        colBackground: Colors.methods.transparentize(Colors.colLayer2, 0.75)
        colors: root.colors
        releaseAction: () => {
            Globals.main.sidebar.immersed = false
        }
    }
}

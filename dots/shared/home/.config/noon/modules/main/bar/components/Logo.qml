import QtQuick
import qs.common
import qs.common.widgets
import qs.services
import qs.data

BarGroup {
    id: root
    implicitSize: BarData.currentBarExclusiveSize * 0.75
    scale: hoverArea.containsMouse ? 1.05 : 1

    MaterialShape {
        implicitSize: root.implicitSize * 0.9
        shape: Object.keys(this.dict)[Compositor.allCompositors.findIndex(i => i.name === Compositor.currentInfo.name) + 1]
        anchors.centerIn: parent
        color: Colors.colPrimaryContainer

        ShellLogo {
            anchors.centerIn: parent
            z: 999
            implicitSize: 35
            fill: hoverArea.containsMouse ? 1 : 0
        }
    }
    MouseArea {
        id: hoverArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Ipc.call(["noon", "toggle_beam"])
    }

    // FetchPopup {
    //     hoverTarget: hoverArea
    // }
}

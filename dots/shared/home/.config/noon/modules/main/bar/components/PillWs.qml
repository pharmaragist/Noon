import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets

BarGroup {
    id: root
    radius: Rounding.verylarge
    color: eventArea.containsMouse ? Colors.colLayer1Hover : "transparent"

    implicitWidth: grid.implicitWidth + Padding.verylarge * 2
    implicitHeight: grid.implicitHeight + Padding.verylarge * 2

    GridLayout {
        id: grid
        z: 99
        columns: root.vertical ? 1 : -1
        rows: !root.vertical ? 1 : -1
        rowSpacing: Padding.small
        columnSpacing: Padding.small
        anchors.centerIn: parent

        Repeater {
            model: Math.min(Math.max(...Compositor.workspaces.map(ws => ws.id), 2), 10)

            StyledRect {
                readonly property bool isActive: Compositor.monitorFor(root.barRoot)?.activeWorkspace?.id === (index + 1)
                readonly property bool isOccupied: Compositor.workspaces.some(ws => ws.id === (index + 1))
                implicitWidth: getSize(false)
                implicitHeight: getSize(true)
                radius: Rounding.small

                opacity: isActive ? 1.0 : (isOccupied ? 0.6 : 0.2)
                color: isActive ? Colors.colOnSurface : Colors.colOnSurfaceLowEmphasis
                transformOrigin: root.vertical ? Item.Top : Item.Left
                bouncy: true

                function getSize(height) {
                    const inActiveSize = root.barSize / 4;
                    const isMainAxis = root.vertical === height;
                    return (isMainAxis && isActive) ? root.barSize * 0.8 : inActiveSize;
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: Compositor.focusWs(index + 1)
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }

    MouseArea {
        id: eventArea
        z: -1
        propagateComposedEvents: true
        anchors.fill: parent
        scrollGestureEnabled: true
        hoverEnabled: true
        onWheel: event => Compositor.focusWs(`r${event.angleDelta.y < 0 ? '+1' : '-1'}`)
        onClicked: Ipc.call(["noon", "toggle_beam"])
    }
}

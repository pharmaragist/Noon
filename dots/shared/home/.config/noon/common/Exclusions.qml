pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.common
import qs.common.widgets

Singleton {
    id: root

    property var borders: null
    property var table: ({
            right: 0,
            left: 0,
            bottom: 0,
            top: 0
        })
    readonly property int gap: Math.max(1, Mem.wm.gaps_out)
    property var triggers: ({
            right: gap,
            left: gap,
            bottom: gap,
            top: gap
        })

    readonly property int shoulder: 40
    property var _sharedBlobs: ({})
    property bool topHovered: false
    property bool bottomHovered: false
    property bool leftHovered: false
    property bool rightHovered: false

    signal edgeWheel(string side, var wheel)
    signal edgeDropped(string side, var drop)
    signal cornerEntered(string corner)
    signal cornerExited(string corner)
    signal cornerWheel(string corner, var wheel)

    function setHovered(side, value) {
        const key = side + "Hovered";
        if (root[key] !== value)
            root[key] = value;
    }

    function reserve(side, value) {
        if (root.table[side] === value)
            return;
        root.table = Object.assign({}, root.table, {
            [side]: value
        });
    }

    Instantiator {
        model: ["left", "right", "top", "bottom"]

        delegate: StyledPanel {
            id: panel

            required property string modelData
            readonly property bool vertical: modelData === "left" || modelData === "right"
            readonly property int reserved: root.table[modelData] ?? 0
            readonly property int size: Math.max(1, root.triggers[modelData] ?? 0)

            visible: reserved > 0 || (root.triggers[modelData] ?? 0) > 0
            _layer: "Overlay"
            exclusionMode: reserved > 0 ? ExclusionMode.Normal : ExclusionMode.Ignore
            exclusiveZone: reserved
            anchors {
                left: panel.modelData !== "right"
                right: panel.modelData !== "left"
                top: panel.modelData !== "bottom"
                bottom: panel.modelData !== "top"
            }
            implicitWidth: vertical ? size : 0
            implicitHeight: vertical ? 0 : size
            Component.onDestruction: root.setHovered(modelData, false)

            MouseArea {
                property string corner: ""

                function cornerAt(x, y) {
                    const at = panel.vertical ? y : x;
                    const end = (panel.vertical ? height : width) - root.shoulder;
                    if (at >= root.shoulder && at <= end)
                        return "";
                    const first = at < root.shoulder;
                    if (!panel.vertical)
                        return panel.modelData + (first ? "Left" : "Right");
                    return (first ? "top" : "bottom") + (panel.modelData === "left" ? "Left" : "Right");
                }

                function update() {
                    const next = containsMouse ? cornerAt(mouseX, mouseY) : "";
                    root.setHovered(panel.modelData, containsMouse && !next);
                    if (next === corner)
                        return;
                    if (corner)
                        root.cornerExited(corner);
                    corner = next;
                    if (next)
                        root.cornerEntered(next);
                }

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onContainsMouseChanged: update()
                onPositionChanged: update()
                onWheel: wheel => corner ? root.cornerWheel(corner, wheel) : root.edgeWheel(panel.modelData, wheel)

                DropArea {
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onDropped: drop => root.edgeDropped(panel.modelData, drop)
                }
            }
        }
    }
}

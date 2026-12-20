import QtQuick
import Qt5Compat.GraphicalEffects
import qs.common

Item {
    id: root
    anchors {
        left: parent.left
        right: parent.right
        bottom: parent.bottom
    }
    property bool active: false
    property real shown: active ? 0.65 : 0
    property real phase: 0
    property real sway: 0
    readonly property var palette: [Colors.colPrimaryContainer, Colors.colSecondaryContainer, Colors.colTertiaryContainer]
    visible: shown > 0
    opacity: shown
    Behavior on shown {
        Anim {}
    }
    transform: Translate {
        y: (1 - root.shown) * root.height * 0.35 + root.sway * 16
    }

    function at(p) {
        const n = palette.length, q = ((p % n) + n) % n, a = Math.floor(q), c = Qt.color(palette[(a + 1) % n]);
        return Qt.tint(palette[a], Qt.rgba(c.r, c.g, c.b, q - a));
    }

    OpacityMask {
        anchors.fill: parent
        source: Rectangle {
            width: root.width
            height: root.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0
                    color: root.at(root.phase)
                }
                GradientStop {
                    position: 0.25
                    color: root.at(root.phase + 1)
                }
                GradientStop {
                    position: 0.5
                    color: root.at(root.phase + 2)
                }
                GradientStop {
                    position: 0.75
                    color: root.at(root.phase + 3)
                }
                GradientStop {
                    position: 1
                    color: root.at(root.phase + 4)
                }
            }
        }
        maskSource: Rectangle {
            width: root.width
            height: root.height
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#00000000"
                }
                GradientStop {
                    position: 0.45
                    color: "#0f000000"
                }
                GradientStop {
                    position: 0.75
                    color: "#47000000"
                }
                GradientStop {
                    position: 1
                    color: "#d9000000"
                }
            }
        }
    }

    NumberAnimation on phase {
        to: root.palette.length
        duration: 10000
        loops: Animation.Infinite
        running: root.visible
    }

    SequentialAnimation on sway {
        loops: Animation.Infinite
        running: root.visible
        NumberAnimation {
            to: 1
            duration: 3500
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 3500
            easing.type: Easing.InOutSine
        }
    }
}

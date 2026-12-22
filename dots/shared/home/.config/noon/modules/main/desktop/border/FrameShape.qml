import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.common
import qs.common.utils
import qs.common.widgets

Item {
    id: root

    required property Item hole
    readonly property real l: hole.x
    readonly property real t: hole.y
    readonly property real r: hole.x + hole.width
    readonly property real b: hole.y + hole.height
    readonly property real rad: Math.min(Rounding.veryhuge, hole.width / 2, hole.height / 2)
    readonly property color color: Colors.colLayer0
    anchors.fill: parent

    Rectangle {
        x: root.l
        y: root.t
        width: root.hole.width
        height: root.hole.height
        radius: root.rad
        color: "transparent"
        border.width: 8
        border.color: Colors.colShadow
        opacity: 0.65
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1
            blurMax: 48
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill

            startX: 0
            startY: 0
            PathLine {
                x: root.width
                y: 0
            }
            PathLine {
                x: root.width
                y: root.height
            }
            PathLine {
                x: 0
                y: root.height
            }
            PathLine {
                x: 0
                y: 0
            }

            PathMove {
                x: root.l + root.rad
                y: root.t
            }
            PathLine {
                x: root.r - root.rad
                y: root.t
            }
            PathArc {
                x: root.r
                y: root.t + root.rad
                radiusX: root.rad
                radiusY: root.rad
                direction: PathArc.Clockwise
            }
            PathLine {
                x: root.r
                y: root.b - root.rad
            }
            PathArc {
                x: root.r - root.rad
                y: root.b
                radiusX: root.rad
                radiusY: root.rad
                direction: PathArc.Clockwise
            }
            PathLine {
                x: root.l + root.rad
                y: root.b
            }
            PathArc {
                x: root.l
                y: root.b - root.rad
                radiusX: root.rad
                radiusY: root.rad
                direction: PathArc.Clockwise
            }
            PathLine {
                x: root.l
                y: root.t + root.rad
            }
            PathArc {
                x: root.l + root.rad
                y: root.t
                radiusX: root.rad
                radiusY: root.rad
                direction: PathArc.Clockwise
            }
        }
    }
}

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.common
import qs.common.widgets

Item {
    id: root

    property string text: ""
    property string side: "right"
    property color color: Colors.colLayer2
    property color textColor: Colors.colOnLayer1
    property font font: Fonts.request("main", "small")
    property real maxWidth: 240
    property real padX: 14
    property real padY: 9
    property real maxRadius: 16
    property real tailWidth: 14
    property real tailDepth: 7
    property bool shadow: true

    readonly property bool horizontal: side === "left" || side === "right"

    implicitWidth: body.implicitWidth + (horizontal ? tailDepth : 0)
    implicitHeight: body.implicitHeight + (horizontal ? 0 : tailDepth)

    layer.enabled: shadow
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Colors.colShadow
        shadowBlur: 0.75
        blurMax: 16
        shadowVerticalOffset: 3
        shadowOpacity: 0.28
    }

    Shape {
        width: root.tailWidth
        height: root.tailDepth
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true
        rotation: ({
                bottom: 0,
                left: 90,
                top: 180,
                right: -90
            })[root.side] ?? 0
        x: (root.side === "left" ? body.x - height / 2 + 1 : root.side === "right" ? body.x + body.width + height / 2 - 1 : body.x + body.width / 2) - width / 2
        y: (root.side === "top" ? body.y - height / 2 + 1 : root.side === "bottom" ? body.y + body.height + height / 2 - 1 : body.y + body.height / 2) - height / 2

        ShapePath {
            fillColor: root.color
            strokeWidth: 0
            strokeColor: "transparent"

            PathSvg {
                path: `M 0 0 L ${root.tailWidth * 0.37} ${root.tailDepth * 0.85} Q ${root.tailWidth / 2} ${root.tailDepth * 1.08} ${root.tailWidth * 0.63} ${root.tailDepth * 0.85} L ${root.tailWidth} 0 Z`
            }
        }
    }

    Rectangle {
        id: body
        x: root.side === "left" ? root.tailDepth : 0
        y: root.side === "top" ? root.tailDepth : 0
        implicitWidth: label.width + root.padX * 2
        implicitHeight: label.contentHeight + root.padY * 2
        radius: Math.min(root.maxRadius, implicitHeight / 2)
        color: root.color
        antialiasing: true

        StyledText {
            id: label
            anchors.centerIn: parent
            width: Math.min(implicitWidth, root.maxWidth)
            wrapMode: Text.WordWrap
            text: root.text
            color: root.textColor
            font: root.font
        }
    }
}

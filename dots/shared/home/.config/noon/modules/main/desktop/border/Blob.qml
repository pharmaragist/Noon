import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.common
import qs.common.utils
import qs.common.widgets

Item {
    id: root
    property color color: Colors.colLayer0
    property string side: "top"
    property real pos: 0
    property real length: 100
    property real depth: 60
    property bool open: false
    property bool destroyOnClose: false
    property bool dismissOnOutside: false
    property bool focusable: false
    property bool toggleOnStrip: true
    property string style: "bulge"
    property real dimAround: 0
    property real gap: 8
    property bool snap: false
    property bool frozen: false
    property bool mobile: false
    property bool free: false
    property rect freeRect
    property real peel: 0
    property real e: 0
    property real l: length
    property real curPos: pos
    property real p: open ? 1 : 0
    property real floatT: floating ? 1 : peel

    default property alias content: body.data
    readonly property alias hit: hitArea
    readonly property alias area: body
    readonly property bool horiz: side === "top" || side === "bottom"
    readonly property bool floating: style === "float"
    readonly property bool sharp: style === "sharp"
    readonly property bool xlIsStart: side === "top" || side === "right"
    readonly property real m: parent.margins[side]
    readonly property real pad: 24
    readonly property real shadowMax: 40
    readonly property real totalW: l + pad * 2
    readonly property real axisStart: horiz ? parent.margins.left : parent.margins.top
    readonly property real axisEnd: horiz ? parent.margins.right : parent.margins.bottom
    readonly property real axisSpan: horiz ? parent.width : parent.height
    readonly property real gapStart: curPos - axisStart
    readonly property real gapEnd: axisSpan - axisEnd - (curPos + l)
    readonly property bool mergeStart: gapStart <= pad
    readonly property bool mergeEnd: gapEnd <= pad
    readonly property bool mergeL: xlIsStart ? mergeStart : mergeEnd
    readonly property bool mergeR: xlIsStart ? mergeEnd : mergeStart
    readonly property real ft: Math.max(0, Math.min(1, floatT))
    readonly property real pt: Math.max(0, Math.min(1, p))
    readonly property real spanA: mergeStart ? axisStart + inset : curPos
    readonly property real spanB: mergeEnd ? axisSpan - axisEnd - inset : curPos + l
    readonly property real bodySpan: Math.max(0, spanB - spanA)
    readonly property real edgeL: pad - (mergeL ? (xlIsStart ? gapStart : gapEnd) + 1 : 0)
    readonly property real edgeR: pad + l + (mergeR ? (xlIsStart ? gapEnd : gapStart) + 1 : 0)
    readonly property real maxR: sharp ? 0 : Math.min(Rounding.veryhuge, l / 2, depth / 2)
    readonly property real fl: sharp ? 0 : Math.min(pad, l / 2, depth / 2) * pt * (1 - ft)
    readonly property real r: sharp ? 0 : maxR * pt
    readonly property real inset: sharp ? 0 : gap * ft
    readonly property real sf: fl * 0.2
    readonly property real st: r * 0.4477
    readonly property real near: pt * (depth + m + gap) - depth
    readonly property real shownDepth: Math.max(0, depth + (e - depth) * settle)
    readonly property real boxSize: e + (shownDepth - e) * ft
    readonly property real settle: Math.max(0, Math.min(1, (pt - 0.9) / 0.1))
    readonly property real shadowAlpha: Math.min(1, e / 24)
    readonly property point origin: ({
            top: Qt.point(curPos - pad, 0),
            right: Qt.point(parent.width, curPos - pad),
            bottom: Qt.point(curPos + l + pad, parent.height),
            left: Qt.point(0, curPos + l + pad)
        })[side]

    function rectAt(start, size, wide) {
        const a = wide ? spanA : curPos;
        const b = wide ? spanB : curPos + l;
        const x = horiz ? a : (side === "left" ? start : parent.width - start - size);
        const y = horiz ? (side === "top" ? start : parent.height - start - size) : a;
        return Qt.rect(Math.round(x), Math.round(y), Math.round(horiz ? b - a : size), Math.round(horiz ? size : b - a));
    }

    Component.onCompleted: {
        parent.register(root);
        e = Qt.binding(() => open ? depth : 0);
    }
    Component.onDestruction: parent?.unregister(root)
    onEChanged: if (destroyOnClose && !open && e === 0)
        Qt.callLater(root.destroy)

    Behavior on e {
        enabled: !root.snap
        SAnim {}
    }
    Behavior on l {
        enabled: root.e > 0 && !root.frozen
        SAnim {}
    }
    Behavior on curPos {
        enabled: root.e > 0 && !root.frozen
        SAnim {}
    }
    Behavior on p {
        SAnim {}
    }
    Behavior on floatT {
        enabled: !root.mobile
        SAnim {}
    }

    Item {
        id: hitArea

        readonly property real start: root.floating && root.open ? root.m + root.gap : 0
        readonly property real size: root.open ? (root.floating ? root.depth : root.m + root.depth) : root.m
        readonly property rect box: root.free ? root.freeRect : root.rectAt(start, size, true)

        x: box.x
        y: box.y
        width: box.width
        height: box.height

        MouseArea {
            anchors.fill: parent
            acceptedButtons: root.toggleOnStrip ? Qt.LeftButton : Qt.NoButton
            onPressed: mouse => {
                const onStrip = root.horiz ? (root.side === "top" ? mouse.y <= root.m : mouse.y >= height - root.m) : (root.side === "left" ? mouse.x <= root.m : mouse.x >= width - root.m);
                if (!onStrip || (root.floating && root.open))
                    mouse.accepted = false;
            }
            onClicked: root.open = !root.open
        }
    }

    Item {
        id: bulgeLayer

        visible: root.e > 0 && root.ft < 1 && !root.sharp && !root.free
        transformOrigin: Item.TopLeft
        rotation: ({
                top: 0,
                right: 90,
                bottom: 180,
                left: -90
            })[root.side]
        x: Math.round(root.origin.x)
        y: Math.round(root.origin.y)

        Item {
            readonly property real clipL: Math.floor(root.mergeL ? root.edgeL : -root.shadowMax)
            readonly property real clipR: Math.ceil(root.mergeR ? root.edgeR : root.totalW + root.shadowMax)

            x: clipL
            y: Math.floor(root.m)
            width: Math.max(0, clipR - clipL)
            height: Math.ceil(Math.max(0, root.e) + root.fl + root.shadowMax)
            clip: true

            Shape {
                x: -parent.x
                y: -parent.y
                width: Math.ceil(root.totalW / 64) * 64
                height: Math.ceil((root.m + Math.max(0, root.e) + root.fl) / 64) * 64
                preferredRendererType: Shape.CurveRenderer
                layer.enabled: bulgeLayer.visible
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Colors.colShadow
                    shadowBlur: 1
                    blurMax: root.shadowMax
                    shadowOpacity: root.shadowAlpha
                }

                ShapePath {
                    fillColor: root.color
                    strokeColor: "transparent"

                    startX: root.mergeL ? root.edgeL : 0
                    startY: root.m - 1
                    PathLine {
                        x: root.mergeR ? root.edgeR : root.totalW
                        y: root.m - 1
                    }
                    PathLine {
                        x: root.mergeR ? root.edgeR : root.totalW
                        y: root.m
                    }
                    PathLine {
                        x: root.mergeR ? root.edgeR : root.edgeR + root.fl
                        y: root.m
                    }
                    PathCubic {
                        x: root.edgeR
                        y: root.mergeR ? root.m : root.m + root.fl
                        control1X: root.mergeR ? root.edgeR : root.edgeR + root.sf
                        control1Y: root.m
                        control2X: root.edgeR
                        control2Y: root.mergeR ? root.m : root.m + root.sf
                    }
                    PathLine {
                        x: root.edgeR
                        y: root.mergeR ? root.m + root.e + root.fl : root.m + root.e - root.r
                    }
                    PathCubic {
                        x: root.edgeR - (root.mergeR ? root.fl : root.r)
                        y: root.m + root.e
                        control1X: root.edgeR
                        control1Y: root.mergeR ? root.m + root.e + root.sf : root.m + root.e - root.st
                        control2X: root.edgeR - (root.mergeR ? root.sf : root.st)
                        control2Y: root.m + root.e
                    }
                    PathLine {
                        x: root.edgeL + (root.mergeL ? root.fl : root.r)
                        y: root.m + root.e
                    }
                    PathCubic {
                        x: root.edgeL
                        y: root.mergeL ? root.m + root.e + root.fl : root.m + root.e - root.r
                        control1X: root.edgeL + (root.mergeL ? root.sf : root.st)
                        control1Y: root.m + root.e
                        control2X: root.edgeL
                        control2Y: root.mergeL ? root.m + root.e + root.sf : root.m + root.e - root.st
                    }
                    PathLine {
                        x: root.edgeL
                        y: root.mergeL ? root.m : root.m + root.fl
                    }
                    PathCubic {
                        x: root.mergeL ? root.edgeL : root.edgeL - root.fl
                        y: root.m
                        control1X: root.edgeL
                        control1Y: root.mergeL ? root.m : root.m + root.sf
                        control2X: root.edgeL - (root.mergeL ? 0 : root.sf)
                        control2Y: root.m
                    }
                    PathLine {
                        x: root.mergeL ? root.edgeL : 0
                        y: root.m
                    }
                }
            }
        }
    }

    Item {
        readonly property rect box: root.free ? root.freeRect : root.rectAt(root.m * (1 - root.ft) + root.near * root.ft, root.boxSize, true)

        visible: root.e > 0
        clip: !root.free && root.ft === 0 && root.pt < 1
        x: box.x
        y: box.y
        width: box.width
        height: box.height

        Rectangle {
            anchors.fill: parent
            visible: root.e > 0 && (root.free || root.ft > 0 || root.sharp)
            opacity: root.free || root.sharp ? 1 : root.ft
            radius: root.sharp ? 0 : root.maxR
            color: root.color
            layer.enabled: visible
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Colors.colShadow
                shadowBlur: 1
                blurMax: root.shadowMax
                shadowOpacity: root.shadowAlpha
            }
        }

        Item {
            id: body

            readonly property real bodyDepth: root.shownDepth

            clip: true
            width: Math.round(root.free ? parent.width : root.horiz ? root.bodySpan : bodyDepth)
            height: Math.round(root.free ? parent.height : root.horiz ? bodyDepth : root.bodySpan)
            x: Math.round(!root.free && root.ft === 0 && root.side === "left" ? root.e - bodyDepth : 0)
            y: Math.round(!root.free && root.ft === 0 && root.side === "top" ? root.e - bodyDepth : 0)
        }
    }
}

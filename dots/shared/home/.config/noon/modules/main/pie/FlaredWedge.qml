import QtQuick
import qs.common
import qs.common.widgets

Item {
    id: root

    required property real rIn
    required property real rOut
    required property real centerAngle
    required property real spanAngle
    required property bool active
    required property string icon
    property string url: ""
    property string label: ""
    property string badgeText: ""

    property real wedgeGap: 5
    property real cornerR: 10
    property real flarePx: 7
    property bool animateIn: false
    property real _reveal: animateIn ? 0.0 : 1.0
    property real flare: active ? flarePx : 0

    readonly property real _pad: 12
    readonly property real canvasR: rOut + flarePx + _pad

    width: canvasR * 2
    height: canvasR * 2
    x: -canvasR
    y: -canvasR
    opacity: _reveal

    Behavior on flare {
        enabled: Mem.options.pie?.appearance?.animationsEnabled ?? true
        NumberAnimation {
            duration: Animations.durations.expressiveFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }
    }

    Behavior on _reveal {
        enabled: Mem.options.pie?.appearance?.animationsEnabled ?? true
        NumberAnimation {
            duration: Animations.durations.expressiveFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }
    }

    Component.onCompleted: {
        if (animateIn)
            Qt.callLater(() => _reveal = 1.0);
    }

    onFlareChanged: wedgeCanvas.requestPaint()
    on_RevealChanged: wedgeCanvas.requestPaint()
    onActiveChanged: wedgeCanvas.requestPaint()
    onCenterAngleChanged: wedgeCanvas.requestPaint()
    onSpanAngleChanged: wedgeCanvas.requestPaint()
    onRInChanged: wedgeCanvas.requestPaint()
    onROutChanged: wedgeCanvas.requestPaint()

    Canvas {
        id: wedgeCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            const cx = width / 2;
            const cy = height / 2;
            const slide = (1.0 - root._reveal) * -20;
            const ri = root.rIn + root.flare * 0.55 + slide;
            const ro = root.rOut + root.flare + slide;
            if (ri <= 4 || ro <= ri)
                return;

            const cr = Math.min(root.cornerR, (ro - ri) * 0.35);
            const gapIn = (root.wedgeGap / 2) / ri;
            const gapOut = (root.wedgeGap / 2) / ro;
            const a0In = root.centerAngle - root.spanAngle / 2 + gapIn;
            const a1In = root.centerAngle + root.spanAngle / 2 - gapIn;
            const a0Out = root.centerAngle - root.spanAngle / 2 + gapOut;
            const a1Out = root.centerAngle + root.spanAngle / 2 - gapOut;
            if (a1In <= a0In || a1Out <= a0Out)
                return;

            const dOut = cr / ro;
            const dIn = cr / ri;

            ctx.beginPath();
            ctx.arc(cx, cy, ro, a0Out + dOut, a1Out - dOut, false);
            ctx.quadraticCurveTo(
                cx + Math.cos(a1Out) * ro, cy + Math.sin(a1Out) * ro,
                cx + Math.cos(a1Out) * (ro - cr), cy + Math.sin(a1Out) * (ro - cr)
            );
            ctx.lineTo(cx + Math.cos(a1In) * (ri + cr), cy + Math.sin(a1In) * (ri + cr));
            ctx.quadraticCurveTo(
                cx + Math.cos(a1In) * ri, cy + Math.sin(a1In) * ri,
                cx + Math.cos(a1In - dIn) * ri, cy + Math.sin(a1In - dIn) * ri
            );
            ctx.arc(cx, cy, ri, a1In - dIn, a0In + dIn, true);
            ctx.quadraticCurveTo(
                cx + Math.cos(a0In) * ri, cy + Math.sin(a0In) * ri,
                cx + Math.cos(a0In) * (ri + cr), cy + Math.sin(a0In) * (ri + cr)
            );
            ctx.lineTo(cx + Math.cos(a0Out) * (ro - cr), cy + Math.sin(a0Out) * (ro - cr));
            ctx.quadraticCurveTo(
                cx + Math.cos(a0Out) * ro, cy + Math.sin(a0Out) * ro,
                cx + Math.cos(a0Out + dOut) * ro, cy + Math.sin(a0Out + dOut) * ro
            );
            ctx.closePath();

            const base = root.active ? Colors.colPrimaryContainer : Colors.colLayer0;
            ctx.fillStyle = Qt.rgba(base.r, base.g, base.b, root.active ? 0.95 : 0.85);
            ctx.fill();
        }
    }

    Item {
        readonly property real midR: (root.rIn + root.rOut) / 2 + root.flare * 0.8 + (1.0 - root._reveal) * -20
        readonly property bool hasWebUrl: root.url.startsWith("http://") || root.url.startsWith("https://")
        x: root.canvasR + Math.cos(root.centerAngle) * midR - width / 2
        y: root.canvasR + Math.sin(root.centerAngle) * midR - height / 2
        width: 24
        height: 24

        Symbol {
            visible: root.badgeText.length === 0 && (!parent.hasWebUrl || !(favLoader.item?.urlToLoad))
            anchors.centerIn: parent
            text: root.icon
            iconSize: 21
            fill: root.active ? 1 : 0
            color: root.active ? Colors.colOnPrimaryContainer : Colors.colOnLayer0
        }

        StyledText {
            visible: root.badgeText.length > 0
            anchors.centerIn: parent
            text: root.badgeText
            font.pixelSize: 11
            font.weight: Font.Bold
            color: root.active ? Colors.colOnPrimaryContainer : Colors.colOnLayer0
        }

        Loader {
            id: favLoader
            active: root.badgeText.length === 0 && parent.hasWebUrl
            anchors.centerIn: parent
            sourceComponent: Favicon {
                url: root.url
                displayText: root.label
                size: 22
            }
        }
    }
}

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.common
import qs.common.widgets
import "moods.js" as Moods

Item {
    id: root

    property real eyeSize: 19
    property color eyeColor: Colors.colOnLayer1
    property string style: "capsule"
    property string mood: "neutral"
    property int side: -1
    property real depthScale: 1
    property real blink: 0
    property var emotion: Moods.vec(mood)
    property var current: [0, 0, 0, 0]
    property var velocity: [0, 0, 0, 0]
    property var offset: [0, 0, 0]
    property real time: 0
    property real reflex: 0
    property string family: ""
    property string drawn: "neutral"
    property bool settled: false

    readonly property real phase: time / 2.4 % 1
    readonly property var base: Moods.base(style, drawn, side)
    readonly property var shape: Moods.warp(base, Moods.face(current, mood, side), side)
    readonly property var extra: Moods.accent(style, mood, current, side, phase)
    readonly property color tone: Qt.tint(eyeColor, Qt.rgba(1, 0.2, 0.15, Moods.heat(current)))
    readonly property real stretch: Math.max(-0.12, Math.min(0.12, velocity[1] * 0.025))
    readonly property real unit: eyeSize / 30

    function retarget() {
        const name = mood.split(":")[0];
        const jump = Math.hypot(...emotion.map((x, i) => x - current[i])) > 0.6;
        settled = false;
        if (name !== family) {
            family = name;
            time = 0;
        }
        if (jump)
            reflexAnim.restart();
        else
            drawn = Moods.look(mood, emotion);
    }

    function tick(dt) {
        time += dt;
        if (!settled) {
            const s = Moods.spring(current, velocity, emotion, dt * (side > 0 ? 0.88 : 1));
            current = s[0];
            velocity = s[1];
            settled = s[2];
        }
        offset = Moods.follow(offset, Moods.motion(mood, current, phase), dt);
    }

    width: eyeSize
    height: eyeSize
    onEmotionChanged: retarget()
    Component.onCompleted: retarget()

    FrameAnimation {
        running: !!root.visible && (!root.settled || root.mood !== "neutral" || (root.emotion?.some(x => x !== 0) ?? false) || (root.offset?.some(x => Math.abs(x) > 0.01) ?? false))
        onTriggered: root.tick(Math.min(frameTime, 0.033))
    }

    SequentialAnimation {
        id: reflexAnim
        NumberAnimation {
            target: root
            property: "reflex"
            to: 1
            duration: 70
            easing.type: Easing.InQuad
        }
        ScriptAction {
            script: root.drawn = Moods.look(root.mood, root.emotion)
        }
        NumberAnimation {
            target: root
            property: "reflex"
            to: 0
            duration: 140
            easing.type: Easing.OutQuad
        }
    }

    transform: [
        Scale {
            origin.x: root.width / 2
            origin.y: root.height / 2
            xScale: root.depthScale
            yScale: root.depthScale
        },
        Rotation {
            origin.x: root.width / 2
            origin.y: root.height / 2
            angle: root.offset[2]
        },
        Translate {
            x: root.offset[0] * root.unit
            y: root.offset[1] * root.unit
        }
    ]

    component Layer: Item {
        property real unit
        anchors.centerIn: parent
        width: 48 * unit
        height: width
        visible: false
        layer.enabled: true
        layer.smooth: true
    }

    component Canvas48: Shape {
        property real unit
        x: 24 * unit
        y: 24 * unit
        width: 48
        height: 48
        scale: unit
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
    }

    component Fill: ShapePath {
        property string d
        fillColor: "white"
        strokeColor: "transparent"
        PathSvg {
            path: d
        }
    }

    component Stroke: ShapePath {
        property string d
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg {
            path: d
        }
    }

    Item {
        anchors.fill: parent
        transform: Scale {
            origin.x: root.width / 2
            origin.y: root.height / 2
            xScale: 1 - root.stretch / 2
            yScale: (1 - Math.max(root.blink, root.reflex) * 0.9) * (1 + root.stretch)
        }

        Layer {
            id: body
            unit: root.unit
            Canvas48 {
                unit: root.unit
                Fill {
                    d: root.shape.fill
                    fillColor: root.tone
                }
                Stroke {
                    d: root.shape.line
                    strokeColor: root.shape.width ? root.tone : "transparent"
                    strokeWidth: root.shape.width
                }
            }
        }

        Layer {
            id: cut
            unit: root.unit
            Canvas48 {
                unit: root.unit
                Fill {
                    d: root.shape.hole
                }
            }
        }

        MultiEffect {
            anchors.fill: body
            source: body
            maskEnabled: true
            maskSource: cut
            maskInverted: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }

    Layer {
        unit: root.unit
        visible: true
        layer.enabled: false
        Repeater {
            model: 8
            Canvas48 {
                id: fx
                required property int index
                readonly property var a: root.extra[index] || {
                    color: "transparent",
                    line: "",
                    fill: "",
                    width: 0,
                    alpha: 0
                }
                unit: root.unit
                opacity: fx.a.alpha
                Fill {
                    d: fx.a.fill
                    fillColor: fx.a.color
                }
                Stroke {
                    d: fx.a.line
                    strokeColor: fx.a.color
                    strokeWidth: fx.a.width
                }
            }
        }
    }
}

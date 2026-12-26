import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "."
import qs.common
import qs.common.widgets
import qs.services
import "moods.js" as Moods

Item {
    id: root

    property real eyeSize: Math.round(Mem.options.buddy.size / 4)
    property real eyeGap: Math.round(Mem.options.buddy.size / 13.75)
    property real valence: 0
    property real arousal: 0
    property real gazeX: 0
    property real gazeY: 0
    property string emote: ""
    property bool bobbing: false
    property bool glowActive: false
    property color eyeColor: Colors.colOnLayer1
    property color glowColor: Colors.colPrimary
    property real blinkAmt: 0
    property real hopY: 0
    property string shownEmote: ""

    readonly property string _mood: Moods.mood(valence, arousal, shownEmote)
    readonly property var _mouth: Moods.mouthState(shownEmote)

    implicitWidth: eyeSize * 2 + eyeGap
    implicitHeight: eyeSize + 10

    onEmoteChanged: {
        blinkAnim.loops = 1;
        blinkAnim.restart();
    }

    Timer {
        running: root.emote !== "sleep"
        repeat: true
        interval: 3400 + Math.random() * 4400
        onTriggered: {
            blinkAnim.loops = Math.random() < 0.22 ? 2 : 1;
            blinkAnim.restart();
            interval = 3400 + Math.random() * 4400;
        }
    }

    SequentialAnimation {
        id: blinkAnim
        NumberAnimation {
            target: root
            property: "blinkAmt"
            to: 1
            duration: 70
            easing.type: Easing.InQuad
        }
        ScriptAction {
            script: root.shownEmote = root.emote
        }
        NumberAnimation {
            target: root
            property: "blinkAmt"
            to: 0
            duration: 105
            easing.type: Easing.OutQuad
        }
        PauseAnimation {
            duration: 85
        }
    }

    SequentialAnimation {
        running: root.bobbing
        loops: Animation.Infinite
        onStopped: hopReset.restart()
        NumberAnimation {
            target: root
            property: "hopY"
            to: -2.8
            duration: 340
            easing.type: Easing.OutSine
        }
        NumberAnimation {
            target: root
            property: "hopY"
            to: 0
            duration: 340
            easing.type: Easing.InSine
        }
    }

    NumberAnimation {
        id: hopReset
        target: root
        property: "hopY"
        to: 0
        duration: 180
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        running: Boolean(VoiceService.transcribing)
        loops: Animation.Infinite
        onStopped: eyeRow.opacity = 1
        NumberAnimation {
            target: eyeRow
            property: "opacity"
            to: 0.3
            duration: 450
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: eyeRow
            property: "opacity"
            to: 1
            duration: 450
            easing.type: Easing.InOutSine
        }
    }

    Repeater {
        model: root.shownEmote === "sleep" ? 3 : 0

        Text {
            required property int index
            text: "z"
            color: root.eyeColor
            font.pixelSize: 8 + index * 2
            x: root.width * 0.75 + index * 4
            y: 4 - index * 6
            opacity: 0

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                PauseAnimation {
                    duration: index * 350
                }
                NumberAnimation {
                    to: 1
                    duration: 350
                }
                NumberAnimation {
                    to: 0
                    duration: 700
                }
                PauseAnimation {
                    duration: (2 - index) * 350
                }
            }
        }
    }

    Item {
        anchors.centerIn: parent
        width: eyeRow.width + 12
        height: root.eyeSize + 8

        transform: [
            Translate {
                x: root.gazeX * 5
                y: root.gazeY * 4
                Behavior on x {
                    NumberAnimation {
                        duration: 110
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on y {
                    NumberAnimation {
                        duration: 110
                        easing.type: Easing.OutCubic
                    }
                }
            },
            Translate {
                y: root.hopY
            }
        ]

        layer.enabled: root.glowActive
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: root.glowColor
            shadowBlur: 0.72
            shadowOpacity: 0.55
            shadowVerticalOffset: 0
        }

        Row {
            id: eyeRow
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root._mouth.show ? -2.5 : 0
            spacing: root.eyeGap

            Repeater {
                model: [-1, 1]
                Eye {
                    required property int modelData
                    side: modelData
                    eyeSize: root.eyeSize
                    eyeColor: root.eyeColor
                    style: Mem.options.buddy.style ?? "capsule"
                    mood: root._mood
                    blink: root.blinkAmt
                    depthScale: 1 + modelData * root.gazeX * 0.08
                }
            }
        }

        Shape {
            id: mouth
            visible: root._mouth.show
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: eyeRow.bottom
            anchors.topMargin: 1.5
            width: Math.max(1, root._mouth.w)
            height: Math.max(1, root._mouth.h)
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.eyeColor
                strokeColor: "transparent"
                PathSvg {
                    path: Moods.mouthPath(mouth.width, mouth.height, root._mouth.mode)
                }
            }
        }
    }
}

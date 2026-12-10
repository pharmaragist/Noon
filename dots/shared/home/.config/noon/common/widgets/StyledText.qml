import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.functions

Text {
    id: root

    property bool animateChange: false
    property real animationDistanceX: 0
    property real animationDistanceY: 6
    property bool truncate: false
    property int animationDuration: Animations.durations.normal
    readonly property var methods: TextUtils

    visible: !!font
    font: Fonts.request("main", "small")

    elide: truncate ? Text.ElideRight : Text.ElideNone
    wrapMode: truncate ? Text.NoWrap : Text.Wrap
    maximumLineCount: truncate ? 1 : undefined

    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignLeft

    color: Colors.m3.m3onBackground ?? "black"
    linkColor: Colors.m3.m3primary

    transform: Translate {
        id: slideTransform
    }

    Behavior on text {
        enabled: root.animateChange

        SequentialAnimation {
            alwaysRunToEnd: true

            ParallelAnimation {
                Anim {
                    target: root
                    property: "opacity"
                    to: 0
                    duration: root.animationDuration * 0.6
                }
                Anim {
                    target: slideTransform
                    property: "x"
                    to: -root.animationDistanceX * 0.5
                    duration: root.animationDuration * 0.6
                }
                Anim {
                    target: slideTransform
                    property: "y"
                    to: -root.animationDistanceY * 0.5
                    duration: root.animationDuration * 0.6
                }
            }

            PropertyAction {}

            PropertyAction {
                target: slideTransform
                property: "x"
                value: root.animationDistanceX
            }
            PropertyAction {
                target: slideTransform
                property: "y"
                value: root.animationDistanceY
            }

            ParallelAnimation {
                Anim {
                    target: root
                    property: "opacity"
                    to: 1
                    duration: root.animationDuration
                }
                Anim {
                    target: slideTransform
                    property: "x"
                    to: 0
                    duration: root.animationDuration
                }
                Anim {
                    target: slideTransform
                    property: "y"
                    to: 0
                    duration: root.animationDuration
                }
            }
        }
    }
}

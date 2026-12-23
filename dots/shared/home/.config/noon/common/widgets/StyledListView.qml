import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import qs.common
import qs.common.widgets
import qs.services

ListView {
    id: root

    property real removeOvershoot: 100
    property int dragIndex: -1
    property real dragDistance: 0
    property bool popin: true
    property bool clip: false
    property color colBackground: "transparent"
    property int radius: Rounding.large
    property bool animateAppearance: true
    property bool animateMovement: false
    property bool reverseRemoveDirection: false
    property bool fasterInteractions: Mem.options.interactions.scrolling.fasterTouchpadScroll
    property var _model

    property alias hinter: hinter
    property real scrollTargetY: 0
    property real touchpadScrollFactor: Mem.options.interactions.scrolling.touchpadScrollFactor ?? 100
    property real mouseScrollFactor: Mem.options.interactions.scrolling.mouseScrollFactor ?? 50
    property real mouseScrollDeltaThreshold: Mem.options.interactions.scrolling.mouseScrollDeltaThreshold ?? 120
    property bool hint: true
    readonly property var _currentItem: root.currentItem && root.currentItem !== null ? root.currentItem : null
    function resetDrag() {
        root.dragIndex = -1;
        root.dragDistance = 0;
    }
    ScriptModel {
        id: scripted
        values: root?._model ?? []
    }
    model: (_model && scripted) ? scripted : []
    spacing: 5
    maximumFlickVelocity: 1000
    boundsBehavior: Flickable.StopAtBounds

    onContentYChanged: {
        if (!scrollAnim.running)
            root.scrollTargetY = root.contentY;
    }
    layer.enabled: root.clip

    ScrollEdgeFade {
        id: hinter
        anchors.margins: -parent?.anchors.margins
        visible: root.hint
        target: root
        vertical: true
    }

    Rectangle {
        z: -1
        anchors.fill: parent
        color: root.colBackground
    }

    MouseArea {
        propagateComposedEvents: true
        scrollGestureEnabled: enabled
        enabled: root.fasterInteractions
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: function (wheelEvent) {
            const delta = wheelEvent.angleDelta.y / root.mouseScrollDeltaThreshold;
            var scrollFactor = Math.abs(wheelEvent.angleDelta.y) >= root.mouseScrollDeltaThreshold ? root.mouseScrollFactor : root.touchpadScrollFactor;
            const maxY = Math.max(0, root.contentHeight - root.height);
            const base = scrollAnim.running ? root.scrollTargetY : root.contentY;
            var targetY = Math.max(0, Math.min(base - delta * scrollFactor * 0.08, maxY));
            root.scrollTargetY = targetY;
            root.contentY = targetY;
            wheelEvent.accepted = true;
        }
    }

    ScrollBar.vertical: StyledScrollBar {}

    Behavior on contentY {
        Anim {
            id: scrollAnim

            duration: Animations.durations.small
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }
    }

    add: Transition {
        Anim {
            properties: root.popin ? "opacity,scale" : "opacity"
            from: 0
            to: 1
            duration: Animations.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }
    }

    addDisplaced: Transition {
        Anim {
            properties: "y"
            duration: Animations.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }

        Anim {
            properties: root.popin ? "opacity,scale" : "opacity"
            to: 1
            duration: Animations.durations.normal
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Animations.curves.expressiveFastSpatial
        }
    }

    displaced: Transition {
        ParallelAnimation {
            Anim {
                properties: "y"
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }

            Anim {
                properties: root.popin ? "opacity,scale" : "opacity"
                to: 1
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }
        }
    }

    move: Transition {
        ParallelAnimation {
            Anim {
                properties: "y"
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }

            Anim {
                properties: root.popin ? "opacity,scale" : "opacity"
                to: 1
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }
        }
    }

    moveDisplaced: Transition {
        ParallelAnimation {
            Anim {
                properties: "y"
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }

            Anim {
                properties: root.popin ? "opacity,scale" : "opacity"
                to: 1
                duration: Animations.durations.normal
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }
        }
    }

    remove: Transition {
        ParallelAnimation {
            Anim {
                properties: "x"
                to: (root.reverseRemoveDirection ? -1 : 1) * root.width + root.removeOvershoot
                duration: Animations.durations.large
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }

            Anim {
                properties: "opacity"
                to: 0
                duration: Animations.durations.large
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Animations.curves.expressiveFastSpatial
            }
        }
    }

    removeDisplaced: Transition {
        ParallelAnimation {
            Anim {
                properties: "y"
            }

            Anim {
                properties: root.popin ? "opacity,scale" : "opacity"
                to: 1
            }
        }
    }

    layer.effect: OpacityMask {

        maskSource: Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
        }
    }
    readonly property Component highlighter: Item {
        z: -1
        y: root._currentItem?.y
        anchors.horizontalCenter: parent.horizontalCenter
        width: root._currentItem?.width
        height: root._currentItem?.height

        Behavior on y {
            SAnim {}
        }

        StyledRect {
            anchors.centerIn: parent
            width: root._currentItem?.width * 0.75
            height: root._currentItem?.height * 0.65
            radius: width / 2
            color: Colors.colSecondaryContainer
        }
    }
}

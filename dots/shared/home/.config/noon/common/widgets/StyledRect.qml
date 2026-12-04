import QtQuick
import Quickshell.Widgets
import qs.common
import qs.common.widgets

ClippingRectangle {
    id: root

    readonly property Component animComp: Anim {}
    readonly property Component sAnimComp: SAnim {}
    readonly property int diagonal: Math.sqrt(width * width + height * height)

    property bool enableAnimations: true
    property bool enableBorders: false
    property bool animateSize: true
    property bool bouncy: true

    property int rightRadius: -1
    property int leftRadius: -1
    property int topRadius: -1
    property int bottomRadius: -1
    property int implicitSize
    property int animationDuration: Animations.durations.normal
    property var colors: Colors
    property var animProps: ({})
    property color fillColor: colors.colPrimaryContainer
    property color animatedColor: fillColor

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    topRightRadius: rightRadius >= 0 ? rightRadius : topRadius >= 0 ? topRadius : radius
    bottomRightRadius: rightRadius >= 0 ? rightRadius : bottomRadius >= 0 ? bottomRadius : radius
    topLeftRadius: leftRadius >= 0 ? leftRadius : topRadius >= 0 ? topRadius : radius
    bottomLeftRadius: leftRadius >= 0 ? leftRadius : bottomRadius >= 0 ? bottomRadius : radius
    color: animatedColor
    border.color: enableBorders ? colors.colOutline : "transparent"
    border.width: enableBorders ? 1 : 0

    function getAnimation(parent, bouncy = root.bouncy, props = root.animProps) {
        let comp = bouncy ? sAnimComp : animComp;
        return comp.createObject(parent, Object.assign({}, {
            duration: root.animationDuration
        }, props));
    }

    Behavior on animatedColor {
        enabled: root.enableAnimations
        CAnim {
            duration: root.animationDuration
        }
    }

    Behavior on opacity {
        enabled: root.enableAnimations
        animation: root.getAnimation(this)
    }

    Behavior on scale {
        enabled: root.enableAnimations
        animation: root.getAnimation(this)
    }

    Behavior on y {
        enabled: root.enableAnimations
        animation: root.getAnimation(this)
    }

    Behavior on implicitWidth {
        enabled: root.enableAnimations
        animation: root.getAnimation(this)
    }

    Behavior on implicitHeight {
        enabled: root.enableAnimations
        animation: root.getAnimation(this)
    }

    Behavior on width {
        enabled: root.enableAnimations && root.animateSize
        animation: root.getAnimation(this)
    }

    Behavior on height {
        enabled: root.enableAnimations && root.animateSize
        animation: root.getAnimation(this)
    }
}

import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Effects
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services

Image {
    id: root

    property bool blur: false
    property color tintColor: Colors.m3.m3surfaceTint
    property bool tint: false
    property real tintLevel: 0.5
    property int blurSize: 1
    property int blurMax: 70

    retainWhileLoading: true
    visible: opacity > 0
    opacity: (status === Image.Ready) ? 1 : 0
    fillMode: Image.PreserveAspectCrop
    layer.enabled: root.blur

    Behavior on opacity {
        Anim {}
    }
    ColorOverlay {
        source: root
        anchors.fill: parent
        color: Colors.methods.transparentize(root.tintColor, 1 - root.tintLevel)
    }

    layer.effect: MultiEffect {
        source: root

        blurEnabled: root.blur
        blurMax: root.blurMax
        blur: root.blurSize
    }
}

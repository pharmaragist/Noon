import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import QtQuick.Controls
import qs.common

Item {
    id: btn

    property string icon: ""
    property int size: iconSize * 2
    property int iconSize: 26
    property bool toggled: false
    property real fill: 1

    signal clicked

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? 1 : 0.4
    scale: area.pressed ? 0.85 : 1

    Behavior on scale {
        Anim {}
    }

    Symbol {
        anchors.centerIn: parent
        icon: btn.icon
        iconSize: btn.iconSize
        color: btn.toggled ? root.trackColors.colPrimary : root.trackColors.colOnLayer0
        fill: btn.toggled ? 1 : btn.fill
        animateChange: true
        animationDuration: Animations.durations.normal
    }

    Rectangle {
        width: 4
        height: 4
        radius: 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        color: root.trackColors.colPrimary
        opacity: btn.toggled ? 1 : 0
        scale: btn.toggled ? 1 : 0.4

        Behavior on opacity {
            Anim {}
        }
        Behavior on scale {
            Anim {}
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        onClicked: btn.clicked()
    }
}

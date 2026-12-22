import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.common
import qs.common.widgets

TabButton {
    id: button

    property string buttonText
    property string buttonIcon
    property real minimumWidth: 110
    property bool selected: false
    property var colors: Colors
    property color colBackground: Colors.methods.transparentize(colors.colLayer0, 1)
    property color colBackgroundHover: colors.colLayer1Hover
    property color colRipple: colors.colLayer1Active
    property color colActive: colors.colPrimary
    property color colInactive: colors.colOnLayer1
    readonly property int tabContentWidth: contentItem.implicitWidth

    implicitWidth: Math.max(tabContentWidth, minimumWidth)
    implicitHeight: 50
    focusPolicy: Qt.NoFocus

    onPressed: {
        fade.stop();
        ripple.x = pressX;
        ripple.y = pressY;
        ripple.opacity = 1;
        grow.to = 2 * Math.hypot(Math.max(pressX, width - pressX), Math.max(pressY, height - pressY));
        grow.restart();
    }
    onReleased: fade.restart()
    onCanceled: fade.restart()

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Anim {
        id: grow
        target: ripple
        property: "size"
        from: 0
    }

    Anim {
        id: fade
        target: ripple
        property: "opacity"
        to: 0
    }

    background: Rectangle {
        id: bg

        radius: Rounding.small
        color: button.hovered ? button.colBackgroundHover : button.colBackground
        layer.enabled: ripple.visible
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: bg.width
                height: bg.height
                radius: bg.radius
            }
        }

        Behavior on color {
            CAnim {}
        }

        Item {
            id: ripple

            property real size: 0
            width: size
            height: size
            opacity: 0
            visible: opacity > 0 && size > 0
            transform: Translate {
                x: -ripple.size / 2
                y: -ripple.size / 2
            }

            RadialGradient {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: button.colRipple
                    }
                    GradientStop {
                        position: 0.3
                        color: button.colRipple
                    }
                    GradientStop {
                        position: 0.5
                        color: Qt.alpha(button.colRipple, 0)
                    }
                }
            }
        }
    }

    contentItem: Item {
        implicitWidth: content.implicitWidth

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: Padding.tiny

            Symbol {
                Layout.alignment: Qt.AlignHCenter
                visible: !!button.buttonIcon
                text: button.buttonIcon
                fill: button.selected ? 1 : 0
                font.pixelSize: Fonts.sizes.huge
                color: button.selected ? button.colActive : button.colInactive
                Behavior on color {
                    CAnim {}
                }
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: button.buttonText
                font.pixelSize: Fonts.sizes.small
                color: button.selected ? button.colActive : button.colInactive
                Behavior on color {
                    CAnim {}
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import qs.common
import qs.common.widgets

CheckBox {
    id: root

    property int boxSize: 20
    property int stateLayerSize: 40
    property color checkedColor: Colors.colPrimary
    property color checkColor: Colors.colOnPrimary
    property color uncheckedBorderColor: Colors.colOnLayer1
    property color labelColor: Colors.colOnLayer1

    implicitWidth: Math.max(stateLayerSize, leftPadding + contentItem.implicitWidth + rightPadding)
    implicitHeight: Math.max(stateLayerSize, Math.max(indicator.implicitHeight, contentItem.implicitHeight) + topPadding + bottomPadding)

    padding: 0
    spacing: text.length > 0 ? Padding.normal : 0
    hoverEnabled: true

    Material.accent: root.checkedColor
    Material.foreground: root.labelColor

    indicator: Item {
        implicitWidth: root.stateLayerSize
        implicitHeight: root.stateLayerSize
        x: root.leftPadding
        y: (root.height - height) / 2

        Rectangle {
            anchors.centerIn: parent
            width: root.stateLayerSize
            height: root.stateLayerSize
            radius: Rounding.full
            color: root.checkState !== Qt.Unchecked ? root.checkedColor : root.uncheckedBorderColor
            opacity: root.pressed ? 0.14 : (root.hovered || root.visualFocus ? 0.08 : 0)

            Behavior on opacity {
                Anim {}
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.boxSize
            height: root.boxSize
            radius: 6
            color: root.checkState !== Qt.Unchecked ? root.checkedColor : "transparent"
            border.width: root.checkState !== Qt.Unchecked ? 0 : 2
            border.color: root.uncheckedBorderColor
            scale: root.pressed ? 0.92 : 1

            Behavior on color {
                CAnim {}
            }

            Behavior on scale {
                Anim {}
            }

            Symbol {
                anchors.centerIn: parent
                text: root.checkState === Qt.PartiallyChecked ? "remove" : "check"
                font.pixelSize: root.boxSize - 4
                color: root.checkColor
                opacity: root.checkState !== Qt.Unchecked ? 1 : 0
                scale: root.checkState !== Qt.Unchecked ? 1 : 0.6

                Behavior on opacity {
                    Anim {}
                }

                Behavior on scale {
                    SAnim {}
                }
            }
        }
    }

    contentItem: StyledText {
        visible: root.text.length > 0
        text: root.text
        color: root.enabled ? root.labelColor : Colors.t(root.labelColor, 0.38)
        font: Fonts.request("main", "normal")
        leftPadding: root.indicator.width + root.spacing
        verticalAlignment: Text.AlignVCenter
    }
}

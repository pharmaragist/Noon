import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledRect {
    id: root

    required property var task
    required property int todoIndex
    property bool isSelected: false
    property bool isFirst: true
    property bool isLast: true

    signal editRequested(int index, string content)

    readonly property bool isDone: TodoService.isDone(task)
    readonly property bool hasDue: task.due !== -1 && Boolean(task.due)
    readonly property bool showActions: hover.hovered || isSelected

    implicitHeight: Math.max(52, row.implicitHeight + Padding.normal * 2)
    color: hover.hovered || isSelected ? Colors.colLayer3 : Colors.colLayer2
    topRadius: isFirst ? Rounding.large : Rounding.verysmall
    bottomRadius: isLast ? Rounding.large : Rounding.verysmall

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    HoverHandler {
        id: hover
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: Padding.normal
        anchors.rightMargin: Padding.normal
        spacing: Padding.small

        StyledCheckBox {
            checked: root.isDone
            onToggled: TodoService.setDone(root.todoIndex, checked)
        }

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: root.task.content
            opacity: root.isDone ? 0.55 : 1
            color: Colors.colOnLayer1
            font: Fonts.request("main", "normal", {
                strikeout: root.isDone,
                hintingPreference: Font.PreferNoHinting
            })
        }

        StyledRect {
            visible: root.hasDue && !root.showActions
            height: 22
            width: dueText.implicitWidth + Padding.normal * 2
            radius: Rounding.full
            color: Colors.colSurfaceContainerHigh

            StyledText {
                id: dueText
                anchors.centerIn: parent
                text: String(root.task.due)
                color: Colors.colSubtext
                font: Fonts.request("main", "verysmall", {
                    fontFeatures: {
                        tnum: 1
                    }
                })
            }
        }

        RowLayout {
            visible: root.showActions
            spacing: 0

            RippleButton {
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Rounding.full
                onClicked: root.editRequested(root.todoIndex, root.task.content)
                contentItem: Symbol {
                    anchors.centerIn: parent
                    text: "edit"
                    font.pixelSize: Fonts.sizes.small
                    color: Colors.colOnLayer1
                }
            }

            RippleButton {
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Rounding.full
                onClicked: TodoService.deleteItem(root.todoIndex)
                contentItem: Symbol {
                    anchors.centerIn: parent
                    text: "close"
                    font.pixelSize: Fonts.sizes.small
                    color: Colors.colOnLayer1
                }
            }
        }
    }
}

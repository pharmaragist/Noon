import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

SwipeActionCard {
    id: root

    required property var task
    required property int todoIndex
    property bool isSelected: false
    property bool isFirst: true
    property bool isLast: true
    property bool editing: false

    readonly property bool isDone: TodoService.isDone(task)
    readonly property bool hasDue: task.due !== -1 && Boolean(task.due)

    implicitHeight: Math.max(52, (content?.implicitHeight ?? 0) + Padding.normal * 2)
    itemKey: String(todoIndex)
    enableGestures: !editing
    color: isSelected || editing ? Colors.colLayer3 : Colors.colLayer2
    radius: isFirst || isLast ? Rounding.large : Rounding.verysmall

    leftActionIcon: "edit"
    leftActionColor: Colors.m3.m3primary
    leftActionIconColor: Colors.m3.m3onPrimary
    toggleLeftFillOnClick: false
    leftAction: () => root.startEdit()

    rightActionIcon: "delete"
    rightActionColor: Colors.colError
    rightActionIconColor: Colors.colOnError
    rightAction: () => TodoService.deleteItem(root.todoIndex)

    clickAction: () => {
        if (!root.editing)
            TodoService.setDone(root.todoIndex, !root.isDone);
    }

    function startEdit() {
        root.editing = true;
        Qt.callLater(() => content?.focusEditor());
    }

    contentItem: RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Padding.normal
        anchors.rightMargin: Padding.normal
        spacing: Padding.small

        function focusEditor() {
            editInput.text = root.task.content;
            editInput.forceActiveFocus();
            editInput.cursorPosition = editInput.length;
        }

        function commitEdit() {
            const next = editInput.text.trim();
            if (next && next !== root.task.content)
                TodoService.editItem(root.todoIndex, next);
            root.editing = false;
        }

        StyledCheckBox {
            checked: root.isDone
            onToggled: TodoService.setDone(root.todoIndex, checked)
        }

        StyledText {
            visible: !root.editing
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

        TextArea {
            id: editInput

            visible: root.editing
            Layout.fillWidth: true
            padding: 0
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            color: Colors.colOnLayer1
            selectionColor: Colors.colPrimaryContainer
            selectedTextColor: Colors.colOnPrimaryContainer
            font: Fonts.request("main", "normal", {
                hintingPreference: Font.PreferNoHinting
            })
            background: null

            Keys.onPressed: event => {
                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                    event.accepted = true;
                    row.commitEdit();
                } else if (event.key === Qt.Key_Escape) {
                    event.accepted = true;
                    root.editing = false;
                }
            }
        }

        StyledRect {
            visible: root.hasDue && !root.isSelected && !root.editing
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
    }
}

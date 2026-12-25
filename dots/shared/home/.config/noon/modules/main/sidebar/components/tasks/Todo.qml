import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    property bool separateDone: true
    property bool doneExpanded: false
    property string activeDrawerKey: ""
    color: Colors.colLayer1

    onContentFocusRequested: {
        list.currentIndex = activeEntries.values.length > 0 ? 0 : -1;
        list.forceActiveFocus();
    }

    function _filter(onlyDone) {
        const query = root.debouncedQuery.toLowerCase();
        const seen = new Set();
        const out = [];
        const src = TodoService.list;

        for (let i = 0; i < src.length; i++) {
            const task = src[i];
            if (!task)
                continue;
            const done = TodoService.isDone(task);
            if (onlyDone !== null && done !== onlyDone)
                continue;
            if (query && !task.content.toLowerCase().includes(query))
                continue;
            if (seen.has(task.content))
                continue;
            seen.add(task.content);
            out.push({
                task,
                index: i
            });
        }
        return out;
    }

    ScriptModel {
        id: activeEntries
        values: root._filter(root.separateDone ? false : null)
    }

    ScriptModel {
        id: doneEntries
        values: root.separateDone ? root._filter(true) : []
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Padding.large
        spacing: Padding.normal

        StyledListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            popin: false
            animateAppearance: true
            animateMovement: true
            spacing: 2
            hinter.color: Colors.colLayer1
            fasterInteractions: false
            model: activeEntries
            delegate: TodoCard {
                required property var modelData
                required property int index

                width: list.width
                task: modelData.task
                todoIndex: modelData.index
                isSelected: list.activeFocus && list.currentIndex === index
                isFirst: index === 0
                isLast: index === list.count - 1
                activeDrawerKey: root.activeDrawerKey
                onRequestDrawerOpen: root.activeDrawerKey = itemKey
                onRequestDrawerClose: if (root.activeDrawerKey === itemKey)
                    root.activeDrawerKey = ""
            }

            Keys.onPressed: event => {
                const entry = activeEntries.values[currentIndex] ?? null;
                const item = currentItem;

                if (event.modifiers === Qt.ControlModifier) {
                    switch (event.key) {
                    case Qt.Key_N:
                        addDialog.show = true;
                        event.accepted = true;
                        return;
                    case Qt.Key_Delete:
                        if (entry)
                            TodoService.deleteItem(entry.index);
                        event.accepted = true;
                        return;
                    case Qt.Key_Right:
                        if (item?.canSwipeRight)
                            item.snap(item.rightRevealProgress > 0.1 ? 0 : item.revealWidth);
                        event.accepted = true;
                        return;
                    case Qt.Key_Left:
                        if (item?.canSwipeLeft)
                            item.snap(item.leftRevealProgress > 0.1 ? 0 : -item.revealWidth);
                        event.accepted = true;
                        return;
                    }
                }

                switch (event.key) {
                case Qt.Key_Slash:
                    if (root.focus)
                        root.searchFocusRequested();
                    break;
                case Qt.Key_Up:
                    if (currentIndex <= 0) {
                        currentIndex = -1;
                        root.searchFocusRequested();
                    } else {
                        currentIndex--;
                    }
                    break;
                case Qt.Key_Down:
                    if (currentIndex < count - 1)
                        currentIndex++;
                    break;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (item?.leftRevealProgress > 0.6) {
                        item.leftAction();
                        item.resetDrawer();
                    } else if (item?.rightRevealProgress > 0.6) {
                        item.rightAction();
                        item.resetDrawer();
                    } else if (entry) {
                        TodoService.toggle(entry.index);
                    }
                    break;
                case Qt.Key_Space:
                    if (entry)
                        TodoService.toggle(entry.index);
                    break;
                case Qt.Key_Escape:
                    if (item?.isOpen)
                        item.snap(0);
                    else
                        root.dismiss();
                    break;
                default:
                    return;
                }
                event.accepted = true;
            }
        }

        ColumnLayout {
            visible: root.separateDone && doneEntries.values.length > 0
            Layout.fillWidth: true
            spacing: Padding.small

            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.small

                RippleButton {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    buttonRadius: Rounding.large
                    onClicked: root.doneExpanded = !root.doneExpanded
                    contentItem: RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Padding.normal
                        anchors.rightMargin: Padding.normal
                        spacing: Padding.small

                        Symbol {
                            text: root.doneExpanded ? "expand_more" : "chevron_right"
                            font.pixelSize: Fonts.sizes.normal
                            color: Colors.colSubtext
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `Done (${doneEntries.values.length})`
                            color: Colors.colSubtext
                            font.pixelSize: Fonts.sizes.small
                        }
                    }
                }

                RippleButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Rounding.full
                    onClicked: TodoService.removeDone()
                    contentItem: Symbol {
                        anchors.centerIn: parent
                        text: "delete_sweep"
                        font.pixelSize: Fonts.sizes.normal
                        color: Colors.colSubtext
                    }
                }
            }

            StyledListView {
                id: doneList
                visible: root.doneExpanded
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 240)
                clip: true
                spacing: 2
                animateMovement: true
                model: doneEntries

                delegate: TodoCard {
                    required property var modelData
                    required property int index
                    anchors.left: parent?.left
                    anchors.right: parent?.right
                    task: modelData.task
                    todoIndex: modelData.index
                    isFirst: index === 0
                    isLast: index === doneList.count - 1
                    activeDrawerKey: root.activeDrawerKey
                    onRequestDrawerOpen: root.activeDrawerKey = itemKey
                    onRequestDrawerClose: if (root.activeDrawerKey === itemKey)
                        root.activeDrawerKey = ""
                }
            }
        }
    }

    PagePlaceholder {
        shown: activeEntries.values.length === 0 && (!root.separateDone || doneEntries.values.length === 0)
        anchors.centerIn: parent
        icon: "add_task"
        shape: MaterialShape.Clover8Leaf
        title: "No Current Tasks"
    }

    NewTodoItemDialog {
        id: addDialog
    }
}

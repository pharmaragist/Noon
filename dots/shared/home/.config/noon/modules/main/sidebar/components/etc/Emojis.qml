import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    readonly property int columns: expanded ? 10 : 5

    function dispatchCurrent() {
        const items = filteredModel.values;
        if (!items.length)
            return;
        const idx = gridView.currentIndex >= 0 && gridView.currentIndex < items.length ? gridView.currentIndex : 0;
        const e = items[idx].emoji;
        ClipboardService.copy(e);
        EmojisService.recordEmojiUse(e);
        root.dismiss();
    }

    ScriptModel {
        id: filteredModel
        values: {
            const all = EmojisService.list;
            const q = root.debouncedQuery.toLowerCase().trim();

            if (q === "") {
                const frequent = EmojisService.frequentEmojis;
                if (frequent.length > 0) {
                    const freqObjs = frequent.map(fChar => all.find(e => e.emoji === fChar)).filter(Boolean);
                    const others = all.filter(e => !frequent.includes(e.emoji));
                    return [...freqObjs, ...others].slice(0, 150);
                }
                return all.slice(0, 150);
            }

            return all.filter(e => e.name.toLowerCase().includes(q) || e.category.toLowerCase().includes(q) || e.subcategory.toLowerCase().includes(q) || e.emoji.includes(q)).slice(0, 100);
        }
    }

    StyledGridView {
        id: gridView
        anchors.fill: parent
        columns: root.columns
        clip: true
        keyNavigationEnabled: false
        currentIndex: -1
        model: filteredModel
        add: null
        populate: null
        addDisplaced: null
        remove: null
        removeDisplaced: null
        Connections {
            target: root
            function onContentFocusRequested() {
                if (gridView.count > 0) {
                    gridView.currentIndex = 0;
                    gridView.forceActiveFocus();
                }
            }
        }

        delegate: StyledRect {
            id: emojiButton
            required property int index
            required property var modelData

            implicitHeight: gridView.cellHeight
            implicitWidth: gridView.cellWidth
            property bool isSelected: gridView.currentIndex === index && gridView.activeFocus

            radius: Rounding.large
            color: isSelected ? Colors.colSecondaryContainerActive : (eventArea.containsMouse ? Colors.colSecondaryContainerHover : "transparent")

            MouseArea {
                id: eventArea
                hoverEnabled: true
                anchors.fill: parent
                onReleased: {
                    root.dismiss();
                    ClipboardService.copy(modelData.emoji);
                    EmojisService.recordEmojiUse(modelData.emoji);
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: modelData.emoji
                font.pixelSize: Math.max(1, Math.round(emojiButton.implicitHeight / 1.5))
            }
        }

        Keys.onPressed: event => {
            if (event.modifiers & Qt.ControlModifier)
                return;
            const cols = root.columns;
            if (event.key === Qt.Key_Up) {
                if (currentIndex < cols) {
                    currentIndex = -1;
                    root.searchFocusRequested();
                } else {
                    currentIndex -= cols;
                }
            } else if (event.key === Qt.Key_Down) {
                if (currentIndex < 0 && count > 0)
                    currentIndex = 0;
                else if (currentIndex + cols < count)
                    currentIndex += cols;
            } else if (event.key === Qt.Key_Left) {
                if (currentIndex > 0)
                    currentIndex--;
            } else if (event.key === Qt.Key_Right) {
                if (currentIndex < count - 1)
                    currentIndex++;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (currentIndex >= 0 && currentIndex < filteredModel.values.length)
                    root.dispatchCurrent();
            } else if (event.key === Qt.Key_Escape) {
                root.dismiss();
            } else
                return;
            event.accepted = true;
        }
    }

    PagePlaceholder {
        shown: gridView.count === 0
        title: qsTr("No emojis found")
        icon: "sentiment_dissatisfied"
        anchors.centerIn: parent
    }
}

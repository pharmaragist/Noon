import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.services
import qs.common.widgets
import qs.common.utils

Item {
    function focusView() {
        if (list.count > 0) {
            list.currentIndex = 0;
            list.forceActiveFocus();
        }
    }

    function navigateUp() {
        if (list.currentIndex > 0)
            list.currentIndex--;
    }

    function navigateDown() {
        if (list.currentIndex < list.count - 1)
            list.currentIndex++;
    }

    function navigateLeft() {}
    function navigateRight() {}

    function selectEntry(item) {
        if (!item)
            return;
        ClipboardService.copy(item);
        NoonUtils.playSound("message");
        root.dispatch(item.text);
    }

    function dispatchCurrent() {
        if (list.currentIndex >= 0 && list.currentIndex < filteredModel.values.length)
            selectEntry(filteredModel.values[list.currentIndex]);
    }

    ScriptModel {
        id: filteredModel
        values: {
            const entries = ClipboardService.entries;
            if (!entries.length)
                return [];

            const query = searchInput.text.trim().toLowerCase();
            if (!query)
                return entries;

            return entries.filter(item => item.text.toLowerCase().includes(query));
        }
    }

    StyledListView {
        id: list
        anchors.fill: parent
        spacing: 2
        hint: false
        clip: true
        radius: Rounding.huge
        keyNavigationEnabled: false
        highlightFollowsCurrentItem: true
        highlightMoveDuration: 150
        model: filteredModel
        currentIndex: -1

        delegate: StyledLoader {
            id: loader
            required property int index
            required property var modelData
            readonly property bool isSelected: list.currentIndex === index

            anchors.left: parent?.left
            anchors.right: parent?.right
            height: modelData.isImage ? 140 : 64
            sourceComponent: modelData.isImage ? imageDelegate : textDelegate

            binds: ({
                itemData: () => modelData,
                rowIndex: () => index,
                selected: () => this.isSelected
            })
        }

        Component {
            id: imageDelegate

            StyledRect {
                property var itemData
                property int rowIndex: -1
                property bool selected: false

                color: selected ? Colors.colPrimaryContainer : Colors.colLayer2
                topRadius: rowIndex === 0 ? Rounding.huge : 2
                bottomRadius: rowIndex === list.count - 1 ? Rounding.huge : 2
                clip: true

                StyledImage {
                    anchors.fill: parent
                    anchors.margins: 4
                    source: "file://" + (itemData?.imagePath ?? "")
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: list.currentIndex = rowIndex
                    onPositionChanged: if (list.currentIndex !== rowIndex) list.currentIndex = rowIndex
                    onClicked: selectEntry(itemData)
                }
            }
        }

        Component {
            id: textDelegate

            StyledDelegateItem {
                property var itemData
                property int rowIndex: -1
                property bool selected: false
                readonly property bool isColor: Colors.methods.isValidColor(title)

                toggled: selected
                shape: MaterialShape.Shape.Clover4Leaf
                title: itemData?.text ?? ""
                subtext: qsTr("Text")
                materialIcon: "content_paste"
                topRadius: rowIndex === 0 ? Rounding.huge : 2
                bottomRadius: rowIndex === list.count - 1 ? Rounding.huge : 2
                colBackground: isColor ? itemData.text.trim() : colors.colLayer2
                colTitle: !hovered && isColor ? Colors.methods.getReadableColOn(colBackground) : colors.colOnLayer2
                colSubtext: !hovered && isColor ? Colors.methods.colorWithLightness(colTitle, 0.2) : colors.colSubtext

                onHoveredChanged: if (hovered) list.currentIndex = rowIndex
                releaseAction: () => selectEntry(itemData)
            }
        }
    }
}

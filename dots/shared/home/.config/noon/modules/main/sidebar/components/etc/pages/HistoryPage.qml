import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    function dispatchCurrent() {
        const items = filteredModel.values;
        if (!items.length)
            return;
        const idx = listView.currentIndex >= 0 && listView.currentIndex < items.length ? listView.currentIndex : 0;
        ClipboardService.copyByIndex(items[idx].index);
        NoonUtils.playSound("message");
        root.dismiss();
    }

    onContentFocusRequested: {
        if (listView.count > 0) {
            listView.currentIndex = 0;
            listView.forceActiveFocus();
        }
    }

    ScriptModel {
        id: filteredModel
        values: {
            const entries = ClipboardService.entries;
            if (!entries.length)
                return [];

            const query = root.debouncedQuery.trim().toLowerCase();
            if (!query)
                return entries;

            return entries.filter(item => item.text.toLowerCase().includes(query));
        }
    }

    StyledListView {
        id: listView
        hint: true
        hinter.anchors.margins: -Padding.large
        hinter.color: Colors.colLayer1
        anchors.margins: Padding.large
        anchors.fill: parent
        animateAppearance: true
        animateMovement: true
        popin: true
        spacing: Padding.small
        clip: true
        keyNavigationEnabled: false
        model: filteredModel
        currentIndex: -1
        highlightFollowsCurrentItem: true
        highlightMoveDuration: 150

        delegate: StyledLoader {
            id: loader
            required property int index
            required property var modelData
            readonly property bool isSelected: listView.currentIndex === index

            anchors.left: parent?.left
            anchors.right: parent?.right

            height: modelData.isImage ? 140 : 70

            sourceComponent: modelData.isImage ? imageDelegate : textDelegate

            binds: ({
                itemData: () => modelData,
                selected: () => loader.isSelected
            })
        }

        Component {
            id: imageDelegate

            StyledRect {
                property var itemData
                property bool selected: false
                readonly property bool alternateStripes: Mem.options.sidebar.appearance.alternateListStripes
                color: selected ? Colors.colSecondaryContainerActive : alternateStripes && (index % 2 === 0) ? "transparent" : Colors.colLayer2
                radius: Rounding.small
                clip: true
                border.width: selected ? 2 : 0
                border.color: Colors.colPrimary

                StyledImage {
                    anchors.fill: parent
                    anchors.margins: 4
                    source: "file://" + itemData.imagePath
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false

                    onStatusChanged: {
                        if (status === Image.Error) {
                            console.warn("Failed to load image at index:", itemData.index);
                        }
                    }
                }

                StyledRect {
                    anchors.fill: parent
                    visible: selected
                    color: Colors.methods.transparentize(Colors.colPrimaryContainerHover, 0.85)

                    MaterialShapeWrappedSymbol {
                        anchors {
                            bottom: parent.bottom
                            right: parent.right
                            margins: Padding.large
                        }
                        color: Colors.colPrimaryContainer
                        colSymbol: Colors.colOnPrimaryContainer
                        text: "image"
                        padding: 12
                        iconSize: 20
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        ClipboardService.copyByIndex(itemData.index);
                        NoonUtils.playSound("message");
                        root.dismiss();
                    }
                }
            }
        }

        Component {
            id: textDelegate

            StyledDelegateItem {
                property var itemData
                property bool selected: false
                readonly property bool isColor: Colors.methods.isValidColor(title)
                readonly property bool alternateStripes: Mem.options.sidebar.appearance.alternateListStripes

                toggled: selected
                shape: MaterialShape.Shape.Clover4Leaf
                title: itemData.text
                subtext: qsTr("Text")
                materialIcon: "content_paste"
                colBackground: isColor ? itemData.text : alternateStripes && (index % 2 === 0) ? "transparent" : colors.colLayer2
                colTitle: !hovered && isColor ? Colors.methods.getReadableColOn(colBackground) : colors.colOnLayer2
                colSubtext: !hovered && isColor ? Colors.methods.colorWithLightness(colTitle, 0.2) : colors.colSubtext
                releaseAction: () => {
                    ClipboardService.copyByIndex(itemData.index);
                    NoonUtils.playSound("message");
                    root.dismiss();
                }
            }
        }

        Keys.onPressed: event => {
            if (event.modifiers & Qt.ControlModifier)
                return;
            if (event.key === Qt.Key_Up) {
                if (currentIndex <= 0) {
                    currentIndex = -1;
                    root.searchFocusRequested();
                } else {
                    currentIndex--;
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                if (currentIndex < count - 1) {
                    currentIndex++;
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (currentIndex >= 0 && currentIndex < filteredModel.values.length) {
                    root.dispatchCurrent();
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Delete) {
                if (currentIndex >= 0 && currentIndex < filteredModel.values.length) {
                    ClipboardService.deleteEntry(filteredModel.values[currentIndex].index);
                    if (currentIndex >= count - 1) {
                        currentIndex = Math.max(-1, count - 2);
                    }
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Escape) {
                root.dismiss();
                event.accepted = true;
            }
        }
    }

    PagePlaceholder {
        shown: listView.count === 0
        title: root.debouncedQuery ? qsTr("No matches found") : qsTr("Clipboard is empty")
        icon: root.debouncedQuery ? "search_off" : "content_paste"
        anchors.centerIn: parent
    }
}

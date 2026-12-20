import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.common
import qs.common.widgets
import qs.services
import qs.data

import "components/plugins"
import "components/cast"
import "components/apps"
import "components/notes"
import "components/timers"
import "components/apis"
import "components/beats"
import "components/sounds"
import "components/etc"
import "components/notifs"
import "components/settings"
import "components/shelf"
import "components/tasks"
import "components/view"
import "components/wallpapers"
import "components/widgets"

import "immersive/beats"
import "immersive/stream"

Item {
    id: root

    required property var panelWindow
    readonly property bool hovered: rail?.hovered ?? false
    readonly property alias rail: rail
    readonly property var colors: SidebarData.getColors(selectedCategory)
    readonly property bool overlayAllowed: Mem.options.sidebar.behavior.enableResizeOverlay && SidebarData.isLazy(selectedCategory)
    readonly property bool isResizing: overlayAllowed && ((panelWindow?.resizing ?? false) || settling)
    readonly property int targetWidth: panelWindow?.sidebarWidth ?? panelWindow?.baseWidth
    readonly property var focusItem: mainContentLoader._item?.mainLoader?.item
    readonly property bool rtl: !!(panelWindow.rightMode ^ Mem.options.sidebar.navRail.reverse)
    readonly property real railSpacing: SidebarData.getPadding(selectedCategory) ?? Padding.normal
    property bool auxVisible: false
    property bool settling: false
    property string selectedCategory: ""
    property string auxCategory: ""
    property string auxSearchText: ""
    property int selectedTabIndex: 0
    property int resizeDuration: parent?.animationDuration ?? 300

    function dismiss() {
        panelWindow.hide();
    }

    function changeContent(newCategoryKey) {
        if (!newCategoryKey || !SidebarData.enabledCategories.includes(newCategoryKey) && !SidebarData.isStealth(newCategoryKey))
            return;
        if (selectedCategory === newCategoryKey) {
            panelWindow.hide();
            return;
        }
        if (!panelWindow.show)
            panelWindow.hoverMode = false;
        selectedCategory = newCategoryKey;
    }

    function focusMainSearchInput() {
        focusItem?.forceActiveFocus();
    }

    function toggleAux(categoryKey) {
        if (!SidebarData.enabledCategories.includes(categoryKey))
            return;
        if (auxVisible && auxCategory === categoryKey)
            closeAux();
        else
            openAux(categoryKey);
    }

    function openAux(cat) {
        auxSearchText = "";
        auxCategory = cat;
        auxVisible = true;
    }

    function closeAux() {
        auxVisible = false;
        auxCategory = "";
        auxSearchText = "";
    }

    anchors.fill: parent
    clip: true
    focus: true
    onTargetWidthChanged: if (overlayAllowed) {
        settling = true;
        settleTimer.restart();
    }

    Keys.onPressed: event => {
        const {
            key,
            modifiers: mods
        } = event;
        const isCtrl = mods === Qt.ControlModifier;
        const isShift = mods === Qt.ShiftModifier || mods === (Qt.ControlModifier | Qt.ShiftModifier);
        const ctrlMap = {
            [Qt.Key_O]: () => SidebarData.isExpandable(selectedCategory) && !auxVisible && (panelWindow.expanded = !panelWindow.expanded),
            [Qt.Key_P]: () => panelWindow.pinned = !panelWindow.pinned,
            [Qt.Key_Q]: () => Qt.callLater(closeAux),
            [Qt.Key_R]: () => selectedCategory === "History" && ClipboardService.wipe(),
            [Qt.Key_I]: () => {
                if (SidebarData.isImmersive(selectedCategory))
                    panelWindow.immersed = !panelWindow.immersed;
            }
        };

        if (key === Qt.Key_Slash) {
            focusMainSearchInput();
            event.accepted = true;
        } else if (key === Qt.Key_Escape) {
            dismiss();
            event.accepted = true;
        } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            const target = SidebarData[isShift ? "getPreviousEnabledCategory" : "getNextEnabledCategory"](selectedCategory);
            if (target)
                changeContent(target);
            event.accepted = true;
        } else if (isCtrl && ctrlMap[key]) {
            ctrlMap[key]();
            event.accepted = true;
        }
    }

    Timer {
        id: settleTimer

        interval: root.resizeDuration
        onTriggered: root.settling = false
    }

    Connections {
        target: PolkitService

        function onFlowChanged() {
            if (PolkitService.flow)
                root.changeContent("Auth");
            else
                root.panelWindow.hide();
        }
    }

    RowLayout {
        anchors.fill: parent
        layoutDirection: root.rtl ? Qt.RightToLeft : Qt.LeftToRight
        spacing: root.railSpacing

        SidebarNavigationRail {
            id: rail

            panel: panelWindow
            content: root
            selectedCategory: root.selectedCategory
            colors: root?.colors
            radius: panelWindow.appearanceMode > 0 ? panelWindow.rounding : 0
        }

        Item {
            Layout.fillHeight: true
            Layout.fillWidth: true

            StyledLoader {
                id: mainContentLoader

                active: true
                fade: true
                sourceComponent: root.isResizing ? overlay : contentRow
                anchors.fill: parent

                readonly property Component overlay: ResizeOverlay {
                    cat: root?.selectedCategory ?? ""
                }
                readonly property Component contentRow: Item {
                    id: row

                    readonly property real auxW: root.auxVisible ? (root.panelWindow?.auxWidth ?? 0) : 0
                    readonly property real mainW: Math.max(0, (root.targetWidth || 0) - root.rail.width - root.railSpacing - auxW)
                    readonly property alias mainLoader: mainLoader

                    anchors.fill: parent

                    StyledLoader {
                        id: mainLoader

                        asynchronous: SidebarData.isAsync(root.selectedCategory)
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: row.mainW
                        x: root.rtl ? row.width - width : 0
                        sourceComponent: SidebarData.detachedContent.includes(root.selectedCategory) ? placeholder : content
                        onLoaded: if (ready) {
                            if ("focusItem" in item)
                                item?.focusItem?.forceActiveFocus();
                        }

                        readonly property Component content: ContentChild {
                            colors: root?.colors
                            category: root?.selectedCategory
                            selectedTabIndex: root?.selectedTabIndex
                            anchors.margins: SidebarData.getPadding(root.selectedCategory) ?? Padding.huge
                        }
                        readonly property Component placeholder: PagePlaceholder {
                            colors: root.colors
                            shape: SidebarData.getShape(root.selectedCategory)
                            icon: SidebarData.getIcon(root.selectedCategory)
                            iconSize: 74
                            title: "This Content is Detached"
                            description: "close it so u can access it here"
                        }
                    }

                    VerticalSeparator {
                        visible: root.auxVisible
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        x: root.rtl ? mainLoader.x - width : mainLoader.x + mainLoader.width
                    }

                    StyledLoader {
                        id: auxLoader

                        asynchronous: true
                        visible: root.auxVisible
                        active: root.auxVisible
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: row.auxW
                        x: root.rtl ? mainLoader.x - width : mainLoader.x + mainLoader.width

                        sourceComponent: ContentChild {
                            anchors.margins: SidebarData.getPadding(root.auxCategory) ?? Padding.huge
                            _aux: true
                            category: auxCategory
                            colors: Colors
                        }
                    }
                }
            }
        }
    }

    ActionsMenu {
        id: actionsMenu

        panelWindow: panelWindow

        Connections {
            target: rail

            function onShowContextMenu(category, globalX, globalY) {
                actionsMenu.show(category, globalX, globalY);
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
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
    readonly property alias rail: rail
    readonly property bool hovered: rail.hovered
    readonly property bool rtl: panelWindow.rightMode
    readonly property var colors: SidebarData.getColors(selectedCategory)
    readonly property bool overlayAllowed: Mem.options.sidebar.behavior.enableResizeOverlay && SidebarData.isLazy(selectedCategory)
    readonly property bool isResizing: overlayAllowed && ((panelWindow?.resizing ?? false) || settling)
    readonly property int targetWidth: panelWindow?.sidebarDepth ?? panelWindow?.baseWidth ?? 0
    readonly property real railSpacing: SidebarData.getPadding(selectedCategory) ?? Padding.normal
    readonly property bool immersed: panelWindow.immersed && SidebarData.isImmersive(selectedCategory)
    readonly property var focusItem: mainLoader._item

    property bool settling: false
    property string selectedCategory: ""
    property int selectedTabIndex: 0
    property int resizeDuration: parent?.animationDuration ?? 300

    function dismiss() {
        panelWindow.hide();
    }

    function changeContent(cat) {
        if (!cat || (!SidebarData.enabledCategories.includes(cat) && !SidebarData.isStealth(cat)))
            return;
        if (selectedCategory === cat) {
            panelWindow.hide();
            return;
        }
        if (!panelWindow.show)
            panelWindow.hoverMode = false;
        selectedCategory = cat;
    }

    function focusMainSearchInput() {
        focusItem?.forceActiveFocus();
    }

    anchors.fill: parent
    clip: true
    focus: true
    onTargetWidthChanged: if (overlayAllowed) {
        settling = true;
        settleTimer.restart();
    }

    Keys.onPressed: event => {
        const isCtrl = event.modifiers === Qt.ControlModifier;
        const isShift = event.modifiers === Qt.ShiftModifier || event.modifiers === (Qt.ControlModifier | Qt.ShiftModifier);
        const ctrlActions = {
            [Qt.Key_O]: () => SidebarData.isExpandable(selectedCategory) && (panelWindow.expanded = !panelWindow.expanded),
            [Qt.Key_P]: () => panelWindow.pinned = !panelWindow.pinned,
            [Qt.Key_R]: () => selectedCategory === "History" && ClipboardService.wipe(),
            [Qt.Key_I]: () => SidebarData.isImmersive(selectedCategory) && (panelWindow.immersed = !panelWindow.immersed)
        };

        if (event.key === Qt.Key_Slash) {
            focusMainSearchInput();
        } else if (event.key === Qt.Key_Escape) {
            dismiss();
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const target = SidebarData[isShift ? "getPreviousEnabledCategory" : "getNextEnabledCategory"](selectedCategory);
            if (target)
                changeContent(target);
        } else if (isCtrl && ctrlActions[event.key]) {
            ctrlActions[event.key]();
        } else {
            return;
        }
        event.accepted = true;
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
            panel: root.panelWindow
            content: root
            selectedCategory: root.selectedCategory
            colors: root.colors
        }

        Item {
            id: slot
            readonly property real mainW: Math.max(0, root.targetWidth - rail.width - root.railSpacing)

            Layout.fillHeight: true
            Layout.fillWidth: true

            StyledLoader {
                id: mainLoader
                asynchronous: SidebarData.isAsync(root.selectedCategory)
                fade: true
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: root.immersed ? slot.width : slot.mainW
                x: root.rtl ? slot.width - width : 0
                sourceComponent: root.isResizing ? overlay : SidebarData.detachedContent.includes(root.selectedCategory) ? placeholder : content
                onLoaded: if (ready && item && "focusItem" in item)
                    item.focusItem?.forceActiveFocus()

                readonly property Component overlay: ResizeOverlay {
                    cat: root.selectedCategory
                }
                readonly property Component content: ContentChild {
                    colors: root.colors
                    category: root.selectedCategory
                    selectedTabIndex: root.selectedTabIndex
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
        }
    }
}

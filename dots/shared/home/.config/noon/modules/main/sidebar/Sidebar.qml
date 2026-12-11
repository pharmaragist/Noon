import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

import qs.data
import qs.common
import qs.services
import qs.common.functions
import qs.common.utils
import qs.common.widgets

Scope {
    id: scope

    Variants {
        model: MonitorsInfo.focused

        StyledPanel {
            id: root

            fill: true
            screen: modelData
            name: "sidebar"
            layerName: "blurred_layer"
            _layer: "Top"
            implicitWidth: !pinned ? Screen.width : this.exclusiveZone + rounding
            aboveWindows: true
            keyboardFocus: true
            anchors.left: !root.rightMode || !pinned
            anchors.right: root.rightMode || !pinned
            exclusiveZone: pinned ? layerWidth : 0
            focusHandler.active: root.pinned || root.show
            focusHandler.onCleared: !root.pinned ? root.hide() : null

            dismissArea.target: bg
            dismissArea.active: root.show && !root.pinned

            blur: BlurRegion {
                target: bg
            }

            mask: Region {
                Region {
                    item: hoverArea
                }
                Region {
                    item: bg
                }
                Region {
                    width: dismissArea.visible ? root.width : 0
                    height: dismissArea.visible ? root.height : 0
                }
            }

            property bool hoverMode: true
            property bool pinned: false
            property bool expanded: false
            property bool immersed: false
            property bool reveal: revealCondition
            property int selectedTabIndex: 0
            property alias selectedCategory: content.selectedCategory
            property var _searches: ({})

            readonly property bool isHovered: hoverArea.containsMouse
            readonly property alias content: content
            required property var modelData
            readonly property bool opposeBar: true
            readonly property bool rightMode: opposeBar ? barPosition !== "right" : barPosition !== "left"
            readonly property bool show: !hoverMode
            readonly property bool revealCondition: (!hoverMode || hoverArea.containsMouse || content.hovered) || immersed || PolkitService.flow !== null
            readonly property int rounding: Rounding.verylarge
            readonly property string barPosition: BarData.position
            readonly property int baseWidth: SidebarData.currentSize(hoverMode, root.expanded, selectedCategory) + auxWidth
            readonly property int layerWidth: sidebarWidth + bg.hideMargin
            readonly property int sidebarWidth: {
                if (dragWidth > 0 && !hoverMode && (root.resizing || !root.expanded || !root.immersed))
                    return Math.min(Screen.width - 120, Math.max(Sizes.sidebar.minimum, dragWidth));
                if (root.immersed)
                    return Screen.width - BarData.currentBarExclusiveSize;
                if (root.expanded)
                    return Math.min(Screen.width - 120, baseWidth);
                const saved = (!hoverMode) ? ((Mem.states.sidebar?._sizes) ?? {})[selectedCategory] : undefined;
                if (saved !== undefined)
                    return Math.min(Screen.width - 120, Math.max(Sizes.sidebar.minimum, saved));
                return Math.min(Screen.width - 120, baseWidth);
            }
            property int dragWidth: 0
            property bool resizing: false

            onExpandedChanged: if (!root.resizing)
                dragWidth = 0
            onSelectedCategoryChanged: {
                dragWidth = 0;
                if (!SidebarData.isImmersive(selectedCategory))
                    immersed = false;
            }

            readonly property int auxWidth: content.auxVisible && !hoverMode ? SidebarData.currentSize(false, false, content.auxCategory) : 0
            readonly property int hoverDetectArea: 2
            readonly property int elevation: Sizes.frameThickness + Sizes.hyprland.gapsOut

            function hide() {
                if (pinned)
                    return;
                reveal = false;
                hoverMode = true;
                content.selectedCategory = "";
                if (!pinned)
                    reset_reveal_conditions();
            }

            function detach(cat = selectedCategory) {
                if (SidebarData.isDetachable(cat) && !isDetached()) {
                    const app = SidebarData._get(cat)?.app ?? "Detached";
                    NoonUtils.spawnApp(app, {
                        category: cat
                    });
                }
                hide();
            }
            function isDetached() {
                return SidebarData.detachedContent.includes(root.selectedCategory);
            }
            function setTab(tab) {
                if (tab)
                    root.selectedTabIndex = tab;
            }
            function reveal_content(selectedTab = 0) {
                hoverMode = false;
                content.forceActiveFocus();
            }

            function close_aux() {
                content.closeAux();
            }

            function reset_reveal_conditions() {
                root.reveal = Qt.binding(() => {
                    return root.revealCondition;
                });
            }

            Timer {
                running: MediaPlayerService._playing && Compositor.idleMonitor.isIdle
                interval: 1000
                onTriggered: {
                    root.immersed = true;
                    content.changeContent("Beats");
                }
            }

            Binding {
                target: Globals.main
                property: "sidebar"
                value: root
            }

            HoverHandler {
                id: hoverArea
                implicitWidth: root.hoverDetectArea
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: !root.rightMode ? parent.left : undefined
                anchors.right: root.rightMode ? parent.right : undefined
            }

            StyledRectangularShadow {
                target: bg
                // show: Math.max(bg.anchors.leftMargin, bg.anchors.leftMargin) > -root.sidebarWidth
            }

            PanelRect {
                id: bg
                readonly property int hideMargin: state === "float" ? root.elevation : 0
                bouncy: Mem.options.sidebar.appearance?.bouncy ?? false
                width: root.sidebarWidth
                animationDuration: Animations.durations.normal
                enableAnimations: !root.resizing
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                anchors.left: !rightMode ? parent.left : undefined
                anchors.right: rightMode ? parent.right : undefined
                anchors.leftMargin: !rightMode ? ((!hoverMode || reveal) ? hideMargin : -root.sidebarWidth) : 0
                anchors.rightMargin: rightMode ? ((!hoverMode || reveal) ? hideMargin : -root.sidebarWidth) : 0
                state: immersed ? "sharp" : Mem.options.sidebar.appearance?.style ?? "float"

                Content {
                    id: content
                    panelWindow: root
                    selectedTabIndex: root.selectedTabIndex
                }

                states: [
                    State {
                        name: "float"
                        PropertyChanges {
                            target: bg
                            radius: root.rounding
                            enableBorders: false
                            border.color: content.rail.color
                            anchors.topMargin: root.elevation
                            anchors.bottomMargin: root.elevation
                        }
                    },
                    State {
                        name: "convex"

                        PropertyChanges {
                            target: bg

                            rightRadius: root.rightMode ? 0 : Rounding.massive
                            leftRadius: !root.rightMode ? 0 : Rounding.massive
                        }
                    },
                    State {
                        name: "sharp"
                    },
                    State {
                        name: "concave"
                    }
                ]

                Behavior on anchors.leftMargin {
                    enabled: !root.rightMode
                    animation: bg.getAnimation(this, bg.bouncy, {
                        duration: Animations.durations.verysmall
                    })
                }

                Behavior on anchors.rightMargin {
                    enabled: root.rightMode
                    animation: bg.getAnimation(this, bg.bouncy, {
                        duration: Animations.durations.verysmall
                    })
                }
            }

            StyledRect {
                id: handle
                z: 999
                visible: !root.hoverMode && !root.pinned && !root.immersed && SidebarData.isExpandable(root.selectedCategory) //  && Mem.options.sidebar.behavior?.resizable ?? true
                width: 5
                radius: 10
                height: root.resizing ? 60 : 35
                color: root.resizing ? content.colors.colOnSurface : content.colors.colOutline
                bouncy: true

                anchors.verticalCenter: bg.verticalCenter
                anchors.left: root.rightMode ? bg.left : undefined
                anchors.right: root.rightMode ? undefined : bg.right
                anchors.margins: Padding.verysmall

                MouseArea {
                    id: resizer
                    property point origin
                    property int startWidth
                    anchors.fill: parent
                    enabled: !root.hoverMode && SidebarData.isExpandable(root.selectedCategory)
                    cursorShape: Qt.SizeHorCursor
                    preventStealing: true

                    function resize(dx) {
                        const delta = root.rightMode ? -dx : dx;
                        root.dragWidth = Math.max(Sizes.sidebar.minimum, Math.min(Screen.width - 120, startWidth + delta));
                        if (SidebarData.isExpandable(root.selectedCategory)) {
                            const base = SidebarData.currentSize(false, false, root.selectedCategory);
                            const exp = SidebarData.currentSize(false, true, root.selectedCategory);
                            root.expanded = root.dragWidth >= (base + exp) / 2;
                        }
                    }

                    onPressed: m => {
                        origin = mapToGlobal(m.x, m.y);
                        startWidth = root.sidebarWidth;
                        root.resizing = true;
                    }
                    onPositionChanged: m => {
                        if (pressed)
                            resize(mapToGlobal(m.x, m.y).x - origin.x);
                    }
                    onReleased: {
                        if (root.dragWidth > 0 && !root.expanded) {
                            const stt = Mem.states.sidebar;
                            const sizes = Object.assign({}, stt._sizes ?? {});
                            sizes[root.selectedCategory] = Math.min(Screen.width - 120, Math.max(Sizes.sidebar.minimum, root.dragWidth));
                            stt._sizes = sizes;
                        }
                        root.dragWidth = 0;
                        root.resizing = false;
                        root.content.isResizing = false;
                    }
                    onCanceled: {
                        root.resizing = false;
                        root.content.isResizing = false;
                    }
                    onDoubleClicked: {
                        root.dragWidth = 0;
                        const stt = Mem.states.sidebar;
                        const sizes = Object.assign({}, stt._sizes ?? {});
                        delete sizes[root.selectedCategory];
                        stt._sizes = sizes;
                    }
                }
            }

            RoundCorner {
                id: c1

                visible: bg.state === "concave"
                corner: root.rightMode ? RoundCorner.BottomRight : RoundCorner.BottomLeft
                color: content.colors.colLayer0
                size: root.rounding

                anchors.left: root.rightMode ? undefined : bg.right
                anchors.right: root.rightMode ? bg.left : undefined
                anchors.bottom: bg.bottom
                anchors.bottomMargin: root.barPosition === "bottom" ? 0 : Sizes.frameThickness
            }

            RoundCorner {
                corner: root.rightMode ? RoundCorner.TopRight : RoundCorner.TopLeft

                visible: c1.visible
                color: c1.color
                size: c1.size
                anchors.left: root.rightMode ? undefined : bg.right
                anchors.right: root.rightMode ? bg.left : undefined

                anchors.top: bg.top
                anchors.topMargin: root.barPosition === "top" ? 0 : Sizes.frameThickness
            }

            Connections {
                target: root
                enabled: Mem.options.sidebar.behavior.rememberPinned

                function onSelectedCategoryChanged() {
                    /*
                        Delay Pinning to bypass compositor stutters
                    */
                    NoonUtils.inlineTimer(() => {
                        root.pinned = Mem.states.sidebar._pinned.indexOf(selectedCategory) !== -1;
                    }, bg.animationDuration + 100);
                }

                function onPinnedChanged() {
                    const stt = Mem.states.sidebar;
                    if (pinned) {
                        if (stt._pinned.indexOf(selectedCategory) === -1)
                            stt._pinned.push(selectedCategory);
                    } else {
                        const filtered = stt._pinned.filter(i => i !== selectedCategory);
                        stt._pinned = filtered;
                    }
                }
            }

            Connections {
                target: root
                enabled: Mem.options.sidebar.behavior.rememberExpanded

                function onSelectedCategoryChanged() {
                    root.expanded = Mem.states.sidebar._expanded.indexOf(selectedCategory) !== -1;
                }

                function onExpandedChanged() {
                    const stt = Mem.states.sidebar;
                    if (expanded) {
                        if (stt._expanded.indexOf(selectedCategory) === -1)
                            stt._expanded.push(selectedCategory);
                    } else {
                        const filtered = stt._expanded.filter(i => i !== selectedCategory);
                        stt._expanded = filtered;
                    }
                }
            }

            NpcHandler {
                target: "sidebar"

                function reveal_aux(cat: string) {
                    content.toggleAux(cat);
                }

                function dismiss_aux() {
                    content.closeAux();
                }

                function reveal(cat: string) {
                    content.changeContent(cat);
                }

                function reveal_no(index: int) {
                    const arr = Object.keys(SidebarData?.registry);
                    const cat = arr[index];
                    content.changeContent(cat);
                }

                function pin() {
                    root.pinned = true;
                }

                function unpin() {
                    root.pinned = false;
                }

                function toggle_pin() {
                    root.pinned = !root.pinned;
                }

                function toggle_expand() {
                    root.expanded = !root.expanded;
                }

                function hide() {
                    root.hide();
                }
            }
        }
    }
}

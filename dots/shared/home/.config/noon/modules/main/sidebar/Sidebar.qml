import QtQuick
import Quickshell
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.data
import qs.services

Scope {
    Variants {
        model: MonitorsInfo.main

        MobileBlobPanel {
            id: root

            required property var modelData
            property bool hoverMode: true
            property bool pinned: false
            property bool expanded: false
            property bool immersed: false
            property int selectedTabIndex: 0
            property alias selectedCategory: content.selectedCategory
            property int dragWidth: 0
            property int dragHeight: 0
            property bool resizing: false

            readonly property alias panelContent: content
            readonly property bool rightMode: liveSide === "right"
            readonly property bool show: !hoverMode
            readonly property bool canResize: show && !pinned && !immersed
            readonly property bool canResizeWidth: canResize && SidebarData.isExpandable(selectedCategory)
            readonly property bool edgeHovered: rightMode ? Exclusions.rightHovered : Exclusions.leftHovered
            readonly property int minHeight: 300
            readonly property int defaultHeight: 600
            readonly property int maxWidth: panel?.width ?? 0
            readonly property int maxHeight: Math.max(minHeight, panel?.height ?? 0)
            readonly property int auxWidth: content.auxVisible && show ? SidebarData.currentSize(false, false, content.auxCategory) : 0
            readonly property int sidebarWidth: {
                if (dragWidth > 0 && show && (resizing || !expanded))
                    return clamp(dragWidth, Sizes.sidebar.minimum, maxWidth);
                const saved = show && !expanded ? Mem.states.sidebar?._sizes?.[selectedCategory] : undefined;
                if (saved !== undefined)
                    return clamp(saved, Sizes.sidebar.minimum, maxWidth);
                return Math.min(maxWidth, SidebarData.currentSize(hoverMode, expanded, selectedCategory) + auxWidth);
            }
            readonly property int sidebarHeight: {
                if (dragHeight > 0 && resizing)
                    return clamp(dragHeight, minHeight, maxHeight);
                const saved = Mem.states.sidebar?.appearance?.height;
                return saved > 0 ? clamp(saved, minHeight, maxHeight) : defaultHeight;
            }

            persistKey: "sidebar"
            fullScreen: immersed
            side: BarData.position !== "right" ? "right" : "left"
            bannedSides: ["top", "bottom"]
            movable: !immersed && !resizing && editMode
            targetScreen: modelData
            length: sidebarHeight
            depth: sidebarWidth
            closeDelay: 100
            dismissOnOutside: show && !pinned
            active: show || immersed || resizing || dragging || edgeHovered || hovered || content.hovered || content.width > sidebarWidth || PolkitService.flow !== null || editMode
            style: Mem.options.sidebar.appearance?.style ?? "bulge"

            function clamp(v, lo, hi) {
                return Math.min(hi, Math.max(lo, v));
            }

            function saveSize(w) {
                const sizes = Object.assign({}, Mem.states.sidebar._sizes ?? {});
                if (w === undefined)
                    delete sizes[selectedCategory];
                else
                    sizes[selectedCategory] = w;
                Mem.states.sidebar._sizes = sizes;
            }

            function saveHeight(h) {
                Mem.states.sidebar.appearance.height = h ?? defaultHeight;
            }

            function endResize(save) {
                const w = dragWidth;
                const h = dragHeight;
                dragWidth = 0;
                dragHeight = 0;
                resizing = false;
                if (!save)
                    return;
                if (w > 0 && !expanded)
                    saveSize(w);
                if (h > 0)
                    saveHeight(h);
            }

            function remember(key, on) {
                const rest = Mem.states.sidebar[key].filter(i => i !== selectedCategory);
                Mem.states.sidebar[key] = on ? [...rest, selectedCategory] : rest;
            }

            function hide() {
                if (pinned)
                    return;
                hoverMode = true;
                selectedCategory = "";
            }

            function isDetached() {
                return SidebarData.detachedContent.includes(selectedCategory);
            }

            function detach(cat = selectedCategory) {
                if (SidebarData.isDetachable(cat) && !isDetached())
                    NoonUtils.spawnApp(SidebarData._get(cat)?.app ?? "Detached", {
                        category: cat
                    });
                hide();
            }

            function reveal_content() {
                hoverMode = false;
                content.forceActiveFocus();
            }

            function close_aux() {
                content.closeAux();
            }

            onDismissed: hide()
            onPinnedChanged: if (Mem.options.sidebar.behavior.rememberPinned)
                remember("_pinned", pinned)
            onExpandedChanged: {
                if (!resizing)
                    dragWidth = 0;
                if (Mem.options.sidebar.behavior.rememberExpanded)
                    remember("_expanded", expanded);
            }
            onSelectedCategoryChanged: {
                dragWidth = 0;
                if (!SidebarData.isImmersive(selectedCategory))
                    immersed = false;
                if (Mem.options.sidebar.behavior.rememberPinned)
                    pinned = Mem.states.sidebar._pinned.includes(selectedCategory);
                if (Mem.options.sidebar.behavior.rememberExpanded)
                    expanded = Mem.states.sidebar._expanded.includes(selectedCategory);
            }

            property Binding sidebarBinding: Binding {
                target: Globals.main
                property: "sidebar"
                value: root
            }

            property Timer idleTimer: Timer {
                running: MediaPlayerService._playing && Compositor.idleMonitor.isIdle
                interval: 1000
                onTriggered: {
                    root.immersed = true;
                    content.changeContent("Beats");
                }
            }

            property NpcHandler ipc: NpcHandler {
                target: "sidebar"

                function reveal(cat: string) {
                    content.changeContent(cat);
                }
                function reveal_no(index: int) {
                    content.changeContent(Object.keys(SidebarData?.registry)[index]);
                }
                function reveal_aux(cat: string) {
                    content.toggleAux(cat);
                }
                function dismiss_aux() {
                    content.closeAux();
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

            Item {
                Content {
                    id: content

                    anchors.fill: parent
                    panelWindow: root
                    selectedTabIndex: root.selectedTabIndex
                }

                MouseArea {
                    property point startPos
                    property int startW
                    property int startH

                    z: 999
                    visible: root.canResize
                    width: 20
                    height: 20
                    x: root.rightMode ? 0 : parent.width - width
                    anchors.bottom: parent.bottom
                    cursorShape: root.canResizeWidth ? (root.rightMode ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor) : Qt.SizeVerCursor
                    preventStealing: true

                    onPressed: m => {
                        startPos = mapToGlobal(m.x, m.y);
                        startW = root.sidebarWidth;
                        startH = root.sidebarHeight;
                        root.resizing = true;
                    }
                    onPositionChanged: m => {
                        if (!pressed)
                            return;
                        const pos = mapToGlobal(m.x, m.y);
                        if (root.canResizeWidth) {
                            const dx = pos.x - startPos.x;
                            const cat = root.selectedCategory;
                            const nextW = startW + (root.rightMode ? -dx : dx);
                            const threshold = (SidebarData.currentSize(false, false, cat) + SidebarData.currentSize(false, true, cat)) / 2;
                            root.dragWidth = root.clamp(nextW, Sizes.sidebar.minimum, root.maxWidth);
                            root.expanded = root.dragWidth >= threshold;
                        }
                        root.dragHeight = root.clamp(startH + (pos.y - startPos.y), root.minHeight, root.maxHeight);
                    }
                    onReleased: root.endResize(true)
                    onCanceled: root.endResize(false)
                    onDoubleClicked: {
                        if (root.canResizeWidth)
                            root.saveSize(undefined);
                        root.saveHeight(undefined);
                    }
                }
            }
        }
    }
}

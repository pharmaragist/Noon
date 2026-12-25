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
            property var _searches: ({})
            property int dragDepth: 0
            property int dragLength: 0

            readonly property alias panelContent: content
            readonly property bool rightMode: liveSide === "right"
            readonly property bool show: !hoverMode
            readonly property bool canResize: show && !pinned && !immersed
            readonly property bool canResizeDepth: canResize && SidebarData.isExpandable(selectedCategory)
            readonly property bool edgeHovered: rightMode ? Exclusions.rightHovered : Exclusions.leftHovered
            readonly property int minLength: 300
            readonly property int defaultLength: 600
            readonly property int maxDepth: panel?.width ?? 0
            readonly property int maxLength: Math.max(minLength, panel?.height ?? 0)
            readonly property int sidebarDepth: {
                if (!show)
                    return Math.min(maxDepth, Sizes.sidebar.bar);
                const fallback = SidebarData.currentSize(false, expanded, selectedCategory);
                const saved = expanded ? 0 : (Mem.states.sidebar?._sizes?.[selectedCategory] ?? 0);
                return bound((resizing ? dragDepth : 0) || saved || fallback, Math.min(Sizes.sidebar.minimum, fallback), maxDepth);
            }
            readonly property int reservedDepth: (pinned && show && !immersed) ? sidebarDepth : 0
            readonly property int sidebarLength: {
                const saved = Mem.states.sidebar?.appearance?.height ?? 0;
                return bound((resizing ? dragLength : 0) || saved || defaultLength, minLength, maxLength);
            }

            persistKey: "sidebar"
            fullScreen: immersed
            side: BarData.position !== "right" ? "right" : "left"
            bannedSides: ["top", "bottom"]
            movable: !immersed && !resizing && editMode
            targetScreen: modelData
            length: sidebarLength
            depth: sidebarDepth
            resizableW: canResizeDepth
            resizableH: canResize
            closeDelay: 100
            dismissOnOutside: show && !pinned
            focusable: show && !pinned
            focusItem: content.focusItem?.focusItem ?? content.focusItem ?? content
            active: show || immersed || resizing || dragging || edgeHovered || hovered || content.hovered || PolkitService.flow !== null || editMode
            style: Mem.options.sidebar.appearance?.style ?? "bulge"

            function bound(v, lo, hi) {
                return Math.min(hi, Math.max(lo, v));
            }

            function saveSize(d) {
                const sizes = Object.assign({}, Mem.states.sidebar._sizes ?? {});
                if (d === undefined)
                    delete sizes[selectedCategory];
                else
                    sizes[selectedCategory] = d;
                Mem.states.sidebar._sizes = sizes;
            }

            function saveLength(l) {
                Mem.states.sidebar.appearance.height = l ?? defaultLength;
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

            onResized: (w, h) => {
                if (w)
                    dragDepth = w;
                if (h)
                    dragLength = h;
            }
            onResizeEnded: save => {
                const d = dragDepth;
                const l = dragLength;
                dragDepth = 0;
                dragLength = 0;
                if (!save)
                    return;
                if (d > 0) {
                    const mid = (SidebarData.currentSize(false, false, selectedCategory) + SidebarData.currentSize(false, true, selectedCategory)) / 2;
                    expanded = d >= mid;
                    if (!expanded)
                        saveSize(d);
                }
                if (l > 0)
                    saveLength(l);
            }
            onResizeReset: (w, h) => {
                if (w)
                    saveSize(undefined);
                if (h)
                    saveLength(undefined);
            }
            onDismissed: hide()
            onReservedDepthChanged: Exclusions.reserve(liveSide, reservedDepth)
            onLiveSideChanged: {
                Exclusions.reserve("left", liveSide === "left" ? reservedDepth : 0);
                Exclusions.reserve("right", liveSide === "right" ? reservedDepth : 0);
            }
            Component.onDestruction: Exclusions.reserve(liveSide, 0)
            onPinnedChanged: if (Mem.options.sidebar.behavior.rememberPinned)
                remember("_pinned", pinned)
            onExpandedChanged: if (Mem.options.sidebar.behavior.rememberExpanded)
                remember("_expanded", expanded)
            onSelectedCategoryChanged: {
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
            }
        }
    }
}

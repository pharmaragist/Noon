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

        BlobPanel {
            id: root

            required property var modelData
            property bool hoverMode: true
            property bool pinned: false
            property bool expanded: false
            property bool immersed: false
            property int selectedTabIndex: 0
            property alias selectedCategory: content.selectedCategory
            property int dragWidth: 0
            property bool resizing: false
            readonly property alias panelContent: content
            readonly property bool rightMode: BarData.position !== "right"
            readonly property bool show: !hoverMode
            readonly property bool resizable: show && !pinned && !immersed && SidebarData.isExpandable(selectedCategory)
            readonly property bool edgeHovered: rightMode ? Exclusions.rightHovered : Exclusions.leftHovered
            readonly property int screenW: panel?.width ?? 0
            readonly property int maxWidth: screenW - 120
            readonly property int auxWidth: content.auxVisible && !hoverMode ? SidebarData.currentSize(false, false, content.auxCategory) : 0
            readonly property int baseWidth: SidebarData.currentSize(hoverMode, expanded, selectedCategory) + auxWidth
            readonly property int sidebarWidth: {
                if (immersed)
                    return screenW - BarData.currentBarExclusiveSize;
                if (dragWidth > 0 && show && (resizing || !expanded))
                    return clampWidth(dragWidth);
                const saved = !expanded && show ? Mem.states.sidebar?._sizes?.[selectedCategory] : undefined;
                return saved !== undefined ? clampWidth(saved) : Math.min(maxWidth, baseWidth);
            }

            active: show || edgeHovered || content.hovered || hovered || immersed || PolkitService.flow !== null
            side: rightMode ? "right" : "left"
            targetScreen: modelData
            dismissOnOutside: show && !pinned
            snap: resizing
            pos: 0
            length: panel?.height ?? 0
            depth: sidebarWidth
            style: Mem.options.sidebar.appearance?.style ?? "float"

            function clampWidth(w) {
                return Math.min(maxWidth, Math.max(Sizes.sidebar.minimum, w));
            }

            function saveSize(w) {
                const sizes = Object.assign({}, Mem.states.sidebar._sizes ?? {});
                if (w === undefined)
                    delete sizes[selectedCategory];
                else
                    sizes[selectedCategory] = w;
                Mem.states.sidebar._sizes = sizes;
            }

            function endResize(save) {
                if (save && dragWidth > 0 && !expanded)
                    saveSize(dragWidth);
                dragWidth = 0;
                resizing = false;
            }

            function persist(key, on) {
                const rest = Mem.states.sidebar[key].filter(i => i !== selectedCategory);
                Mem.states.sidebar[key] = on ? [...rest, selectedCategory] : rest;
            }

            function hide() {
                if (pinned)
                    return;
                hoverMode = true;
                content.selectedCategory = "";
            }

            function detach(cat = selectedCategory) {
                if (SidebarData.isDetachable(cat) && !isDetached())
                    NoonUtils.spawnApp(SidebarData._get(cat)?.app ?? "Detached", {
                        category: cat
                    });
                hide();
            }

            function isDetached() {
                return SidebarData.detachedContent.includes(selectedCategory);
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
                persist("_pinned", pinned)
            onExpandedChanged: {
                if (!resizing)
                    dragWidth = 0;
                if (Mem.options.sidebar.behavior.rememberExpanded)
                    persist("_expanded", expanded);
            }
            onSelectedCategoryChanged: {
                dragWidth = 0;
                if (!SidebarData.isImmersive(selectedCategory))
                    immersed = false;
                if (Mem.options.sidebar.behavior.rememberPinned)
                    pinned = Mem.states.sidebar._pinned.indexOf(selectedCategory) !== -1;
                if (Mem.options.sidebar.behavior.rememberExpanded)
                    expanded = Mem.states.sidebar._expanded.indexOf(selectedCategory) !== -1;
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
                    isResizing: root.resizing
                }

                StyledRect {
                    z: 999
                    visible: root.resizable
                    width: 5
                    height: root.resizing ? 60 : 35
                    radius: 10
                    bouncy: true
                    color: root.resizing ? content.colors.colOnSurface : content.colors.colOutline
                    x: root.rightMode ? Padding.verysmall : parent.width - width - Padding.verysmall
                    anchors.verticalCenter: parent.verticalCenter

                    MouseArea {
                        property real startX
                        property int startWidth

                        anchors.fill: parent
                        cursorShape: Qt.SizeHorCursor
                        preventStealing: true
                        onPressed: m => {
                            startX = mapToGlobal(m.x, m.y).x;
                            startWidth = root.sidebarWidth;
                            root.resizing = true;
                        }
                        onPositionChanged: m => {
                            if (!pressed)
                                return;
                            const dx = mapToGlobal(m.x, m.y).x - startX;
                            root.dragWidth = root.clampWidth(startWidth + (root.rightMode ? -dx : dx));
                            const base = SidebarData.currentSize(false, false, root.selectedCategory);
                            const exp = SidebarData.currentSize(false, true, root.selectedCategory);
                            root.expanded = root.dragWidth >= (base + exp) / 2;
                        }
                        onReleased: root.endResize(true)
                        onCanceled: root.endResize(false)
                        onDoubleClicked: root.saveSize(undefined)
                    }
                }
            }
        }
    }
}

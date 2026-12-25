import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.common
import qs.common.widgets
import qs.services
import qs.data

Item {
    id: panel

    required property string category
    required property var colors

    property string previousCategory: ""
    property bool _detached: false
    property bool _expanded: parentRoot?.expanded ?? false
    property int selectedTabIndex: 0
    property var parentRoot: Globals.main.sidebar

    readonly property string path: category ? SidebarData.getComponentPath(category, parentRoot?.immersed) : ""
    readonly property bool effectiveSearchable: !(parentRoot?.immersed ?? false) && SidebarData.isSearchable(category)
    readonly property var focusItem: effectiveSearchable ? searchBar.searchInput : (contentItem?.focusItem ?? contentItem)
    readonly property var contentItem: contentStack.currentItem

    signal contentFocusRequested
    signal searchFocusRequested

    visible: category.length > 0
    anchors.fill: parent

    function cacheTab() {
        const tabs = Mem.states.sidebar.tabIndexCache ?? {};
        Mem.states.sidebar.tabIndexCache = Object.assign({}, tabs, {
            [category]: contentItem.selectedTabIndex
        });
    }

    onPathChanged: path ? contentStack.replace(null, path) : contentStack.clear()
    onCategoryChanged: {
        if (category)
            searchBar.searchText = parentRoot?._searches?.[category] ?? "";
        previousCategory = category;
    }

    Behavior on anchors.margins {
        Anim {
            _duration: "small"
        }
    }

    Connections {
        target: panel.contentItem
        ignoreUnknownSignals: true

        function onSearchFocusRequested() {
            if (panel.effectiveSearchable)
                searchBar.searchInput?.forceActiveFocus();
        }

        function onDismiss() {
            panel.parentRoot?.hide();
        }

        function onExpandRequested() {
            if (panel.parentRoot && SidebarData.isExpandable(panel.category))
                panel.parentRoot.expanded = !panel.parentRoot.expanded;
        }

        function onSelectedTabIndexChanged() {
            panel.cacheTab();
        }
    }

    Timer {
        id: focusTimer

        interval: 100
        onTriggered: panel.focusItem?.forceActiveFocus()
    }

    Timer {
        id: flushTimer

        interval: 300000
        onTriggered: searchBar.flushQueries()
    }

    ColumnLayout {
        spacing: Padding.large
        anchors.fill: parent

        StyledStackView {
            id: contentStack

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            onCurrentItemChanged: if (currentItem) {
                const item = currentItem;
                // Tab
                if ("selectedTabIndex" in item) {
                    const cached = Mem.states.sidebar.tabIndexCache?.[panel.category];
                    if (cached !== undefined)
                        item.selectedTabIndex = cached;
                    else
                        panel.cacheTab();
                }
                if ("debouncedQuery" in item)
                    item.debouncedQuery = Qt.binding(() => searchBar.debouncedQuery);

                if ("detached" in item)
                    item.detached = Qt.binding(() => panel._detached);

                if ("expanded" in item)
                    item.expanded = Qt.binding(() => panel._expanded);

                if ("panelWindow" in item)
                    item.panelWindow = Qt.binding(() => panel.parentRoot);

                focusTimer.restart();
            }
        }

        SearchBar {
            id: searchBar

            root: panel
            colors: panel.colors
            onAccepted: panel.contentItem?.accepted?.()
            onContentFocusRequested: panel.contentItem?.contentFocusRequested?.()
            onDebouncedQueryChanged: {
                if (!panel.parentRoot?._searches)
                    return;
                if (!debouncedQuery) {
                    delete panel.parentRoot._searches[panel.category];
                    return;
                }
                panel.parentRoot._searches[panel.category] = debouncedQuery;
                flushTimer.restart();
            }
        }
    }
}

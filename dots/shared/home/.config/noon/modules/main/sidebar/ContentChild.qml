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
    property bool _aux: false
    property int selectedTabIndex: 0
    property var parentRoot: Globals.main.sidebar

    readonly property string path: category ? SidebarData.getComponentPath(category, !_aux && parentRoot?.immersed) : ""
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

    Binding {
        target: panel.contentItem
        property: "searchQuery"
        value: searchBar.searchText
        when: !!target && "searchQuery" in target
    }

    Binding {
        target: panel.contentItem
        property: "debouncedQuery"
        value: searchBar.debouncedQuery
        when: !!target && "debouncedQuery" in target
    }

    Binding {
        target: panel.contentItem
        property: "detached"
        value: panel._detached
        when: !!target && "detached" in target
    }

    Binding {
        target: panel.contentItem
        property: "expanded"
        value: panel._expanded && !panel._aux
        when: !!target && "expanded" in target
    }

    Binding {
        target: panel.contentItem
        property: "panelWindow"
        value: panel.parentRoot
        when: !!target && "panelWindow" in target
    }

    Connections {
        target: panel.contentItem
        ignoreUnknownSignals: true

        function onSearchFocusRequested() {
            if (!panel._aux && panel.effectiveSearchable)
                searchBar.searchInput?.forceActiveFocus();
        }

        function onDismiss() {
            panel.parentRoot?.hide();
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

    RippleButtonWithIcon {
        z: 999
        visible: panel._aux
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Padding.large
        implicitSize: 45
        materialIcon: "close"
        opacity: this.hovered ? 1 : 0.45
        onClicked: panel.parentRoot?.close_aux()
    }

    ColumnLayout {
        spacing: Padding.large
        anchors.fill: parent

        StyledStackView {
            id: contentStack

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            onCurrentItemChanged: {
                const item = currentItem;
                if (!item)
                    return;
                if ("selectedTabIndex" in item) {
                    const cached = Mem.states.sidebar.tabIndexCache?.[panel.category];
                    if (cached !== undefined)
                        item.selectedTabIndex = cached;
                    else
                        panel.cacheTab();
                }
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
                if (!debouncedQuery)
                    return;
                panel.parentRoot._searches[panel.category] = debouncedQuery;
                flushTimer.restart();
            }
        }
    }
}

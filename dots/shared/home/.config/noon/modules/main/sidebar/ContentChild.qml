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
    visible: category.length > 0
    anchors.fill: parent

    required property string category
    required property var colors

    property string previousCategory: ""
    property bool _detached: false
    property bool _expanded: parentRoot?.expanded ?? false
    property bool _aux: false
    property int selectedTabIndex: 0
    property var parentRoot: Globals.main.sidebar

    readonly property bool effectiveSearchable: !parentRoot.immersed && SidebarData.isSearchable(category)
    readonly property var focusItem: effectiveSearchable ? searchBar.searchInput : (contentItem?.focusItem ?? contentItem)
    readonly property var contentItem: contentStack.currentItem

    signal contentFocusRequested
    signal searchFocusRequested

    onCategoryChanged: {
        if (!category) {
            contentStack.clear();
            previousCategory = category;
            return;
        }
        contentStack.replace(null, SidebarData.getComponentPath(category, parentRoot.immersed));
        previousCategory = category;

        if (category in panel.parentRoot._searches)
            searchBar.searchText = panel.parentRoot._searches[category];
        else
            searchBar.searchText = "";
    }

    Behavior on anchors.margins {
        Anim {
            _duration: "small"
        }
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
        onClicked: Ipc.call(["sidebar", "dismiss_aux"])
    }

    ColumnLayout {
        spacing: Padding.large
        clip: true
        anchors.fill: parent

        StyledStackView {
            id: contentStack
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            onCurrentItemChanged: {
                const _item = contentStack.currentItem;
                if (!_item)
                    return;

                const binds = {
                    "searchQuery": () => searchBar.searchText,
                    "debouncedQuery": () => searchBar.debouncedQuery,
                    "detached": () => panel._detached,
                    "expanded": () => !panel._aux ? panel._expanded : undefined,
                    "panelWindow": () => panel.parentRoot
                };

                for (const [property, value] of Object.entries(binds)) {
                    if (property in _item) {
                        if (property === "expanded" && panel._aux) {
                            continue;
                        }
                        _item[property] = Qt.binding(value);
                    }
                }

                if (_item.searchFocusRequested)
                    _item.searchFocusRequested.connect(() => {
                        if (!panel._aux && searchBar.searchInput && panel.effectiveSearchable)
                            searchBar.searchInput.forceActiveFocus();
                    });

                if (_item.dismiss)
                    _item.dismiss.connect(panel.parentRoot.hide);

                if ("selectedTabIndex" in _item) {
                    const states = Mem.states.sidebar;
                    const cached = states.tabIndexCache;
                    const cacheIndex = () => {
                        states.tabIndexCache = Object.assign({}, cached, {
                            [panel.category]: _item.selectedTabIndex
                        });
                    };
                    if (panel.category in cached)
                        _item.selectedTabIndex = cached[panel.category];
                    else
                        cacheIndex();

                    _item.onSelectedTabIndexChanged.connect(() => {
                        cacheIndex();
                    });
                }

                NoonUtils.inlineTimer(() => {
                    panel.focusItem.forceActiveFocus();
                }, 100);
            }
        }

        SearchBar {
            id: searchBar
            root: panel
            colors: panel.colors

            onAccepted: if (root.contentItem && ("accepted" in root.contentItem))
                root.contentItem.accepted()

            onDebouncedQueryChanged: {
                const query = searchBar.debouncedQuery;
                if (!query)
                    return;
                panel.parentRoot._searches[category] = query;

                // Flush all after 5 mins
                NoonUtils.inlineTimer(() => {
                    searchBar.flushQueries()
                }, 300000);
            }
            onContentFocusRequested: {
                if (panel.contentItem && "contentFocusRequested" in panel.contentItem)
                    panel.contentItem.contentFocusRequested();
            }
        }
    }
}

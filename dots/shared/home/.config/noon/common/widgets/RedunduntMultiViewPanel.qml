import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    required property var tabButtonList
    required property string path
    readonly property var _list: tabButtonList.filter(i => (i?.visible ?? true))
    property bool _pendingFocus: false
    property int padding: 0
    readonly property int totalTabs: _list.length
    readonly property var tab: _list[selectedTabIndex]
    readonly property string source: tab ? path + tab.component + ".qml" : ""
    readonly property var item: {
        const loader = pageRepeater.itemAt(selectedTabIndex);
        return loader ? loader.item : null;
    }

    function focusContent() {
        _pendingFocus = !item;
        item?.contentFocusRequested?.();
    }

    function selectTab(index) {
        selectedTabIndex = Math.max(0, Math.min(index, totalTabs - 1));
    }

    onItemChanged: if (_pendingFocus && item)
        focusContent()
    onSelectedTabIndexChanged: if (selectedTabIndex >= 0)
        Qt.callLater(focusContent)
    onContentFocusRequested: focusContent()

    Connections {
        target: root.item
        ignoreUnknownSignals: true

        function onSearchFocusRequested() {
            root.searchFocusRequested();
        }
        function onDismiss() {
            root.dismiss();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Padding.normal

        StyledLoader {
            readonly property string style: Mem.options.sidebar.appearance.toolbarStyle.toLowerCase()

            Layout.fillWidth: style !== "tertiary"
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Padding.large
            sourceComponent: {
                return {
                    "primary": primaryComponent,
                    "secondary": secondaryComponent,
                    "tertiary": tertiaryComponent
                }[style];
            }
        }

        StackLayout {
            id: stack

            Layout.topMargin: Padding.huge
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            currentIndex: Math.max(0, Math.min(root.selectedTabIndex, root.totalTabs - 1))

            Repeater {
                id: pageRepeater
                model: root._list

                delegate: Loader {
                    id: pageLoader
                    required property int index
                    required property var modelData
                    readonly property bool isCurrent: index === root.selectedTabIndex
                    property bool _everLoaded: isCurrent

                    onIsCurrentChanged: if (isCurrent)
                        _everLoaded = true

                    active: _everLoaded
                    source: active && modelData ? Qt.resolvedUrl(root.path + modelData.component + ".qml") : ""

                    onLoaded: {
                        const page = item;
                        const tab = modelData;
                        if (!page || !tab)
                            return;
                        if (tab.preloadTable) {
                            for (const prop in tab.preloadTable)
                                if (prop in page && prop in root)
                                    page[prop] = Qt.binding(() => root[prop]);
                        } else if (tab.preload && tab.preload in page && tab.preloadData !== undefined) {
                            page[tab.preload] = Qt.binding(() => pageLoader.modelData?.preloadData);
                        }
                        if ("container" in page)
                            page.container = Qt.binding(() => root);
                    }
                }
            }

            Keys.onPressed: event => {
                if (!(event.modifiers & Qt.ControlModifier))
                    return;
                const i = root.selectedTabIndex, n = root.totalTabs;
                if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Right)
                    root.selectTab(i + 1);
                else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_Left)
                    root.selectTab(i - 1);
                else if (event.key === Qt.Key_Tab)
                    root.selectTab((i + 1) % n);
                else if (event.key === Qt.Key_Backtab)
                    root.selectTab((i - 1 + n) % n);
                else if (event.key === Qt.Key_O)
                    root.expandRequested();
                else
                    return;
                event.accepted = true;
            }
        }
    }

    Component {
        id: secondaryComponent
        SecondaryTabBar {
            id: secondaryTabBar
            colors: root.colors
            tabButtonList: root._list
            currentIndex: root.selectedTabIndex
            externalTrackedTab: root.selectedTabIndex
            onCurrentIndexChanged: if (root.selectedTabIndex !== currentIndex)
                root.selectedTabIndex = currentIndex
            Connections {
                target: root
                function onSelectedTabIndexChanged() {
                    if (secondaryTabBar.currentIndex !== root.selectedTabIndex)
                        secondaryTabBar.currentIndex = root.selectedTabIndex;
                }
            }
        }
    }

    Component {
        id: primaryComponent
        PrimaryTabBar {
            id: primaryTabBar
            colors: root.colors
            tabButtonList: root._list
            currentIndex: root.selectedTabIndex
            externalTrackedTab: root.selectedTabIndex
            onCurrentIndexChanged: if (root.selectedTabIndex !== currentIndex)
                root.selectedTabIndex = currentIndex
            Connections {
                target: root
                function onSelectedTabIndexChanged() {
                    if (primaryTabBar.currentIndex !== root.selectedTabIndex)
                        primaryTabBar.currentIndex = root.selectedTabIndex;
                }
            }
        }
    }

    Component {
        id: tertiaryComponent
        Toolbar {
            colors: root.colors

            ToolbarTabBar {
                id: tertiaryTabBar
                colors: root.colors
                Layout.alignment: Qt.AlignHCenter
                tabButtonList: root._list
                currentIndex: root.selectedTabIndex
                onCurrentIndexChanged: if (root.selectedTabIndex !== currentIndex)
                    root.selectedTabIndex = currentIndex
                Connections {
                    target: root
                    function onSelectedTabIndexChanged() {
                        if (tertiaryTabBar.currentIndex !== root.selectedTabIndex)
                            tertiaryTabBar.currentIndex = root.selectedTabIndex;
                    }
                }
            }
        }
    }
}

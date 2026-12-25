import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets
import qs.services
import qs.data

StyledRect {
    id: searchBar
    signal contentFocusRequested
    signal accepted

    required property var colors
    required property var root

    property var action
    property alias searchText: searchInput.text
    property alias searchInput: searchInput
    property string debouncedQuery: ""
    visible: root.effectiveSearchable && root.category !== ""
    Layout.fillWidth: true
    implicitHeight: root.effectiveSearchable ? 65 : 0

    color: searchInput.focus ? colors.colLayer1Active : colors.colLayer1
    radius: Rounding.full

    Timer {
        id: debounceTimer
        interval: 250
        onTriggered: searchBar.debouncedQuery = searchBar.searchText
    }

    onSearchTextChanged: {
        if (!searchText) {
            debounceTimer.stop();
            debouncedQuery = "";
        } else {
            debounceTimer.restart();
        }
    }

    function flushQueries() {
        if (root.parentRoot)
            root.parentRoot._searches = ({});
    }

    RLayout {
        anchors.fill: parent
        anchors.leftMargin: Padding.huge
        anchors.rightMargin: Padding.huge
        spacing: Padding.huge

        MaterialShapeWrappedSymbol {
            iconSize: 18
            implicitSize: 38
            Layout.alignment: Qt.AlignVCenter
            Layout.fillHeight: true
            color: searchInput.focus ? colors.colPrimary : colors.colPrimaryContainer
            colSymbol: searchInput.focus ? colors.colOnPrimary : colors.colOnPrimaryContainer
            shape: searchInput.focus ? MaterialShape.Shape.Cookie12Sided : SidebarData.getShape(root.category)
            text: SidebarData.getIcon(root.category) || ""
            fill: 1
        }

        StyledTextField {
            id: searchInput
            Layout.fillHeight: true
            Layout.fillWidth: true
            colors: searchBar.colors
            background: null
            placeholderText: "Search..."
            color: colors.colOnLayer1
            font: Fonts.request("main", "large")
            onAccepted: searchBar.accepted()
            Keys.onPressed: event => {
                if (!root.effectiveSearchable)
                    return;
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (searchBar.action)
                        searchBar.action();
                    else
                        searchBar.accepted();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down || event.key === Qt.Key_PageDown) {
                    searchBar.contentFocusRequested();
                    event.accepted = true;
                } else if ((event.modifiers & Qt.ControlModifier) && root.contentItem && "selectTab" in root.contentItem) {
                    const i = root.contentItem.selectedTabIndex;
                    const n = root.contentItem.totalTabs;
                    if (event.key === Qt.Key_PageDown)
                        root.contentItem.selectTab(i + 1);
                    else if (event.key === Qt.Key_PageUp)
                        root.contentItem.selectTab(i - 1);
                    else if (event.key === Qt.Key_Tab)
                        root.contentItem.selectTab((i + 1) % n);
                    else if (event.key === Qt.Key_Backtab)
                        root.contentItem.selectTab((i - 1 + n) % n);
                    else
                        return;
                    event.accepted = true;
                }
            }
        }

        RippleButtonWithIcon {
            implicitSize: 38
            colors: searchBar.colors
            colBackground: colors.colLayer2Active
            materialIcon: "close"
            visible: searchInput.text.length > 0
            releaseAction: () => {
                searchInput.clear();
                searchInput.focus = true;
                searchBar.flushQueries();
            }
        }
    }
}

pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks
import qs.common.functions
import qs.modules.waffle.models
import qs.modules.waffle.startMenu
import Quickshell
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick

RowLayout {
    id: root

    property int maxResultsPerCategory: 4
    property int resultLimit: 20
    property StartMenuContext context
    property int currentIndex: context.currentIndex
    property var _lastResults: []
    property LauncherSearchResult _emptyResult: LauncherSearchResult {}
    property LauncherSearchResult _primaryAction: LauncherSearchResult {
        name: resultPreview.entry?.verb ?? ""
        iconName: resultPreview.isAppEntry ? "open_in_new" : "keyboard_return"
        iconType: LauncherSearchResult.IconType.Material
        execute: () => {
            resultPreview.entry?.execute();
        }
    }
    readonly property var _matchedApps: {
        const q = (root.context?.query ?? "").trim().toLowerCase();
        const entries = (DesktopEntries.applications?.values ?? []).filter(app => {
            if (app.noDisplay)
                return false;
            if (!q)
                return true;
            return (app.name ?? "").toLowerCase().includes(q)
                || (app.genericName ?? "").toLowerCase().includes(q)
                || (app.comment ?? "").toLowerCase().includes(q)
                || (app.id ?? "").toLowerCase().includes(q);
        });
        entries.sort((a, b) => {
            if (!q)
                return (a.name ?? "").localeCompare(b.name ?? "");
            const aStarts = (a.name ?? "").toLowerCase().startsWith(q) ? 0 : 1;
            const bStarts = (b.name ?? "").toLowerCase().startsWith(q) ? 0 : 1;
            if (aStarts !== bStarts)
                return aStarts - bStarts;
            return (a.name ?? "").localeCompare(b.name ?? "");
        });
        return entries.slice(0, root.resultLimit);
    }
    function _rebuildResults(): void {
        const prev = root._lastResults;
        const next = root._matchedApps.map((app, i) => searchResultComp.createObject(root, {
            type: qsTr("Apps"),
            category: i === 0 ? qsTr("Best match") : qsTr("Apps"),
            name: app.name ?? app.id,
            iconName: app.icon ?? "",
            iconType: LauncherSearchResult.IconType.System,
            comment: app.comment ?? "",
            rawValue: app.id ?? "",
            execute: () => {
                app.execute();
                Globals.waffle.searchOpen = false;
            }
        }));
        root._lastResults = next;
        resultList.model = next;
        if (root.context) {
            root.context.resultCount = next.length;
            if (root.context.currentIndex !== 0)
                root.context.currentIndex = 0;
        }
        if (prev.length)
            Qt.callLater(() => {
                for (const obj of prev)
                    obj?.destroy();
            });
    }
    on_MatchedAppsChanged: _rebuildResults()
    Component.onCompleted: _rebuildResults()
    Component.onDestruction: {
        for (const obj of _lastResults)
            obj?.destroy();
        _lastResults = [];
    }
    onCurrentIndexChanged: {
        forceCurrentIndex(currentIndex);
    }
    function focusFirstItem() {
        forceCurrentIndex(0);
    }
    function forceCurrentIndex(index) {
        if (context.currentIndex !== index)
            context.currentIndex = index;
    }

    Connections {
        target: context
        function onAccepted() {
            resultList.currentItem?.execute();
        }
    }

    ResultList {
        id: resultList
        Layout.fillHeight: true
        Layout.fillWidth: true
    }
    ResultPreview {
        id: resultPreview
        Layout.preferredWidth: 386
        Layout.leftMargin: 1
        Layout.rightMargin: 1
        entry: resultList.model?.[resultList.currentIndex] ?? root._emptyResult
    }

    component ResultList: WListView {
        id: resultListView
        section {
            criteria: ViewSection.FullString
            property: "category" // This is "type" with tweaks to make it match more closely
            labelPositioning: ViewSection.InlineLabels
            delegate: Item {
                id: sectionButton
                required property string section
                implicitHeight: sectionChoiceButton.implicitHeight + resultListView.spacing
                width: ListView.view?.width
                WChoiceButton {
                    id: sectionChoiceButton
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    implicitHeight: 38
                    contentItem: WText {
                        text: sectionButton.section
                        font.pixelSize: Looks.font.pixelSize.large
                        font.weight: Looks.font.weight.strong
                    }
                    onClicked: {
                        root.context.selectCategory(sectionButton.section);
                    }
                }
            }
        }
        clip: true
        spacing: 4
        currentIndex: root.currentIndex

        // Populated imperatively by root._rebuildResults() to avoid binding loops.
        model: []
        delegate: SearchResultButton {
            required property int index
            required property var modelData
            entry: modelData
            firstEntry: index === 0
            width: ListView.view?.width
            checked: resultListView.currentIndex === index
            onRequestFocus: {
                root.forceCurrentIndex(index);
            }
        }
    }

    component ResultPreview: Rectangle {
        id: resultPreview

        property LauncherSearchResult entry // LauncherSearchResult
        readonly property bool isAppEntry: resultPreview.entry?.type === qsTr("App")

        Layout.fillHeight: true
        color: Looks.colors.bg1
        radius: Looks.radius.large

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 22
            spacing: 13

            ColumnLayout {
                id: mainInfoColumn
                Layout.alignment: Qt.AlignHCenter
                SearchEntryIcon {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    Layout.bottomMargin: 12
                    entry: resultPreview.entry
                    iconSize: 64
                }
                WText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    text: resultPreview.entry?.name || ""
                    font.pixelSize: Looks.font.pixelSize.xlarger
                }
                WText {
                    Layout.alignment: Qt.AlignHCenter
                    text: resultPreview.entry?.type || ""
                    color: Looks.colors.accentUnfocused
                    font.pixelSize: Looks.font.pixelSize.normal
                }
            }
            Rectangle {
                id: resultSeparator
                implicitHeight: 2
                Layout.topMargin: 16
                Layout.fillWidth: true
                color: Looks.colors.bg2Hover
            }
            WListView {
                id: actionsColumn
                Layout.fillHeight: true
                Layout.fillWidth: true
                clip: true
                spacing: 2
                model: [root._primaryAction].concat(resultPreview.entry?.actions ?? [])
                delegate: WButton {
                    id: actionButton
                    required property var modelData
                    width: ListView.view?.width
                    icon.name: modelData.iconName
                    text: modelData.name
                    onClicked: modelData.execute();

                    contentItem: RowLayout {
                        spacing: 11
                        SearchEntryIcon {
                            entry: actionButton.modelData
                            iconSize: 16
                        }
                        WText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            text: actionButton.text
                        }
                    }
                }
            }
        }
    }

    Component {
        id: searchResultComp
        LauncherSearchResult {}
    }
}

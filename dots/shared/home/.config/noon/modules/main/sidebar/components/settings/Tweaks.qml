import QtQuick
import QtQuick.Layouts
import qs.data
import qs.services
import qs.common
import qs.common.widgets

SidebarItemContainer {
    id: root

    readonly property TweaksData tweaksData: TweaksData {}
    property string currentCategory: ""
    property bool showCategories: false
    property var _filteredItems: ({})
    readonly property ListModel itemsModel: ListModel {}

    function syncModel() {
        const q = debouncedQuery?.toLowerCase() ?? "";
        const matches = s => typeof s === "string" && s.toLowerCase().includes(q);
        const items = {};
        let n = 0;
        for (const entry of tweaksData?.tweaks ?? []) {
            if (!(entry.visible ?? true) || currentCategory && entry.section !== currentCategory)
                continue;
            let found = entry.items.filter(i => i.visible ?? true);
            if (q && !matches(entry.section))
                found = found.filter(i => [i.name, i.hint, i.type, i.store, ...(i.values ?? [])].some(matches));
            if (q && !found.length && !matches(entry.section))
                continue;
            items[entry.section] = found;
            itemsModel.set(n++, {
                section: entry.section ?? "",
                icon: entry.icon ?? ""
            });
        }
        if (itemsModel.count > n)
            itemsModel.remove(n, itemsModel.count - n);
        _filteredItems = items;
    }

    onCurrentCategoryChanged: {
        syncModel();
        list.positionViewAtBeginning();
    }
    onDebouncedQueryChanged: syncModel()
    Component.onCompleted: syncModel()

    Connections {
        target: root.tweaksData
        function onTweaksChanged() {
            root.syncModel();
        }
    }

    ColumnLayout {
        anchors.fill: parent

        AccountInfoSection {
            color: "transparent"
            Layout.margins: Padding.large
        }

        StyledListView {
            id: list

            Layout.fillHeight: true
            Layout.fillWidth: true
            radius: Rounding.verylarge
            clip: true
            hint: true
            popin: false
            animateAppearance: false
            reuseItems: false
            spacing: Padding.veryhuge
            model: root.itemsModel

            delegate: ColumnLayout {
                id: section
                required property string section
                required property string icon

                width: ListView.view.width
                spacing: 3

                StyledRect {
                    implicitWidth: header.implicitWidth + Padding.huge * 2
                    implicitHeight: 40
                    radius: Rounding.huge
                    color: Colors.colPrimaryContainer
                    Layout.margins: Padding.large
                    Layout.leftMargin: Padding.large + Padding.normal
                    Layout.bottomMargin: Padding.normal

                    RowLayout {
                        id: header
                        anchors.centerIn: parent
                        spacing: Padding.small

                        Symbol {
                            id: backArrow
                            visible: !!root.currentCategory
                            icon: "arrow_back"
                            iconSize: 18
                            color: Colors.colOnPrimaryContainer
                        }
                        Symbol {
                            icon: section.icon
                            iconSize: 20
                            color: Colors.colOnPrimaryContainer
                        }
                        StyledText {
                            text: section.section
                            font: Fonts.request("title", "normal")
                            color: Colors.colOnPrimaryContainer
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (root.currentCategory) {
                                root.showCategories = mapToItem(backArrow, mouse.x, mouse.y).x >= backArrow.width + 4;
                                root.currentCategory = "";
                            } else if (root.showCategories) {
                                root.showCategories = false;
                                root.currentCategory = section.section;
                            } else {
                                root.showCategories = true;
                            }
                        }
                    }
                }

                Repeater {
                    id: items
                    model: root.showCategories ? [] : root._filteredItems[section.section] ?? []

                    delegate: SettingsItem {
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.leftMargin: Padding.large
                        Layout.rightMargin: Padding.large
                        count: items.count
                        color: Colors.colSurfaceContainerHigh
                        colors: root.colors

                        icon: modelData.icon ?? "settings"
                        name: modelData.name ?? ""
                        description: modelData.hint ?? ""
                        key: modelData.key ?? ""
                        type: modelData.type ?? "switch"
                        store: modelData.store ?? "options"
                        widget: modelData.widget
                        widgetProps: modelData.widgetProps
                        values: modelData.values ?? []
                        minValue: modelData.minValue ?? 0
                        maxValue: modelData.maxValue ?? 100
                        stepValue: modelData.stepValue ?? 0.1
                        actionName: modelData.actionName ?? ""
                        actionIcon: modelData.actionIcon ?? ""
                        canRefresh: modelData.canRefresh ?? false
                        reloadOnChange: modelData.reloadOnChange ?? false
                        fillHeight: modelData.fillHeight ?? false
                        refreshAction: () => modelData.refreshAction?.()
                        releaseAction: () => modelData.releaseAction?.()
                    }
                }

                Item {
                    implicitHeight: Padding.large
                }
            }
        }
    }

    PagePlaceholder {
        anchors.centerIn: parent
        shown: list.count === 0
        icon: "block"
        shape: MaterialShape.Clover4Leaf
        title: "Nothing found"
    }
}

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
        const raw = tweaksData?.tweaks.filter(i => (i.visible ?? true)) ?? [];
        const data = root.currentCategory.length > 0 ? raw.filter(cat => cat.section === root.currentCategory) : raw;

        const q = searchQuery ? searchQuery.toLowerCase() : "";
        const matches = s => typeof s === "string" && s.toLowerCase().includes(q);
        const itemsBySection = {};
        const result = [];

        for (let i = 0; i < data.length; i++) {
            const entry = data[i];
            const visibleItems = entry.items.filter(item => (item.visible ?? true));

            if (!q || matches(entry.section)) {
                result.push(entry);
                itemsBySection[entry.section] = visibleItems;
                continue;
            }

            const matched = visibleItems.filter(item => {
                const mComboBox = item?.values?.some(v => matches(v)) || false;
                return mComboBox || matches(item.name) || matches(item.type) || matches(item.store);
            });
            if (matched.length > 0) {
                result.push(entry);
                itemsBySection[entry.section] = matched;
            }
        }

        root._filteredItems = itemsBySection;

        const minLen = Math.min(itemsModel.count, result.length);
        for (let i = 0; i < minLen; i++) {
            const entry = result[i];
            const row = itemsModel.get(i);
            const nextSection = entry.section ?? "";
            const nextIcon = entry.icon ?? "";
            if (row.section !== nextSection)
                itemsModel.setProperty(i, "section", nextSection);
            if (row.icon !== nextIcon)
                itemsModel.setProperty(i, "icon", nextIcon);
        }
        for (let i = minLen; i < result.length; i++) {
            itemsModel.append({
                section: result[i].section ?? "",
                icon: result[i].icon ?? ""
            });
        }
        if (itemsModel.count > result.length)
            itemsModel.remove(result.length, itemsModel.count - result.length);
    }

    onCurrentCategoryChanged: syncModel()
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
            model: itemsModel

            delegate: StyledRect {
                id: sectionDelegate
                required property int index
                required property string section
                required property string icon

                anchors.right: parent?.right
                anchors.left: parent?.left
                implicitHeight: sectionContent.implicitHeight + Padding.massive
                radius: Rounding.veryhuge
                color: "transparent"

                ColumnLayout {
                    id: sectionContent
                    spacing: 3
                    anchors.fill: parent
                    anchors.margins: Padding.large

                    StyledRect {
                        id: sectionHeaderBackground
                        implicitWidth: children[0]?.implicitWidth + (Padding.huge * 2)
                        implicitHeight: 40
                        radius: Rounding.huge
                        color: Colors.colPrimaryContainer
                        Layout.leftMargin: Padding.normal
                        Layout.bottomMargin: Padding.normal

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: Padding.small

                            Symbol {
                                id: backArrow
                                icon: "arrow_back"
                                iconSize: 18
                                color: Colors.colOnPrimaryContainer
                                visible: root.currentCategory.length > 0
                            }

                            Symbol {
                                icon: sectionDelegate.icon
                                iconSize: 20
                                color: Colors.colOnPrimaryContainer
                                Layout.alignment: Qt.AlignVCenter
                            }

                            StyledText {
                                text: sectionDelegate.section
                                color: Colors.colOnPrimaryContainer
                                font: Fonts.request("title", "normal")
                                Layout.alignment: Qt.AlignVCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: mouse => {
                                if (root.currentCategory.length > 0) {
                                    const pos = mapToItem(backArrow, mouse.x, mouse.y);
                                    if (pos.x >= -4 && pos.x < backArrow.width + 4 && pos.y >= -4 && pos.y < backArrow.height + 4) {
                                        root.currentCategory = "";
                                        root.showCategories = false;
                                        return;
                                    }
                                    root.currentCategory = "";
                                    root.showCategories = true;
                                    return;
                                }

                                if (root.showCategories) {
                                    if (sectionDelegate.section.length > 0) {
                                        root.currentCategory = sectionDelegate.section;
                                        root.showCategories = false;
                                    }
                                    return;
                                }

                                root.showCategories = true;
                            }
                        }
                    }

                    Repeater {
                        id: itemsRepeater
                        model: !root.showCategories ? (root._filteredItems[sectionDelegate.section] ?? []) : []

                        delegate: SettingsItem {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            count: itemsRepeater.count
                            color: Colors.colSurfaceContainerHigh

                            icon: modelData?.icon ?? "settings"
                            name: modelData?.name ?? ""
                            description: modelData?.hint ?? ""
                            widget: modelData?.widget
                            widgetProps: modelData?.widgetProps
                            key: modelData?.key ?? ""
                            type: modelData?.type ?? "switch"
                            store: modelData?.store ?? false

                            canRefresh: modelData?.canRefresh ?? false
                            reloadOnChange: modelData?.reloadOnChange ?? false
                            refreshAction: () => modelData?.refreshAction?.() ?? null
                            releaseAction: () => modelData?.releaseAction?.() ?? null
                            actionIcon: modelData?.actionIcon ?? ""

                            minValue: modelData?.minValue ?? 0.0
                            maxValue: modelData?.maxValue ?? 100.0
                            actionName: modelData?.actionName ?? ""
                            stepValue: modelData?.stepValue ?? 0.1

                            values: modelData?.values ?? []
                            fillHeight: modelData?.fillHeight ?? false
                            colors: root.colors
                        }
                    }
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

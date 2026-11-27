import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets

FloatingWindow {
    id: root

    property var apps: null
    property string windowTitle: "Choose An App"
    property string subtitle: ""
    property string selectedId: ""
    property string query: ""
    property string currentCategory: "All"
    property bool loading: false
    property var pickedCallback: null

    title: root.windowTitle
    minimumSize: Qt.size(900, 620)
    maximumSize: Qt.size(900, 620)
    color: Colors.m3.m3surface

    readonly property var groupNames: ({
            "network": "Internet",
            "webbrowser": "Internet",
            "webapps": "Internet",
            "email": "Internet",
            "chat": "Internet",
            "audio": "Media",
            "audiovideo": "Media",
            "video": "Media",
            "office": "Documents",
            "texteditor": "Documents",
            "viewer": "Documents",
            "development": "Development",
            "ide": "Development",
            "utility": "System",
            "system": "System",
            "filemanager": "System",
            "settings": "System"
        })

    readonly property var appList: {
        const installed = Array.from(DesktopEntries.applications?.values ?? []);
        const source = Array.from(root.apps ?? installed);
        return source.sort((a, b) => String(a?.name ?? a?.id ?? "").localeCompare(String(b?.name ?? b?.id ?? "")));
    }

    readonly property var categories: {
        const values = [];
        const source = root.appList;
        for (let i = 0; i < source.length; i++) {
            const items = root.categoriesFor(source[i]);
            for (let j = 0; j < items.length; j++) {
                if (!values.includes(items[j]))
                    values.push(items[j]);
            }
        }
        return ["All", ...values.sort((a, b) => a.localeCompare(b))];
    }

    readonly property var filteredApps: {
        const text = root.query.trim().toLowerCase();
        const category = root.currentCategory;
        const source = root.appList;
        const out = [];
        for (let i = 0; i < source.length; i++) {
            const app = source[i];
            if (category !== "All" && !root.categoriesFor(app).includes(category))
                continue;
            if (text && !root.searchTextFor(app).includes(text))
                continue;
            out.push(app);
        }
        return out;
    }

    function dismiss() {
        root.destroy();
    }

    function pick(app) {
        if (root.pickedCallback) {
            root.pickedCallback(app);
        } else {
            const entry = root.desktopEntryFor(app);
            if (entry?.execute)
                entry.execute();
        }
        root.dismiss();
    }

    function desktopEntryFor(app) {
        const id = String(app?.id ?? app?.desktopId ?? app?.name ?? "");
        if (!id)
            return null;
        const exact = DesktopEntries.byId(id);
        if (exact)
            return exact;
        const bare = DesktopEntries.byId(id.replace(/\.desktop$/, ""));
        if (bare)
            return bare;
        return DesktopEntries.heuristicLookup(id) ?? null;
    }

    function groupFor(value) {
        const key = String(value).toLowerCase().replace(/[^a-z]/g, "");
        return root.groupNames[key] ?? String(value).trim();
    }

    function categoriesFor(app) {
        const entry = root.desktopEntryFor(app);
        const raw = entry?.categories ?? app?.categories ?? [];
        const values = typeof raw === "string" ? raw.split(";") : Array.from(raw);
        const out = [];
        for (let i = 0; i < values.length; i++) {
            const value = String(values[i]).trim();
            if (!value)
                continue;
            const group = root.groupFor(value);
            if (!out.includes(group))
                out.push(group);
        }
        return out;
    }

    function displayName(app) {
        return root.desktopEntryFor(app)?.name || app?.name || app?.id || "";
    }

    function displayComment(app) {
        const entry = root.desktopEntryFor(app);
        return entry?.description || entry?.genericName || app?.comment || "";
    }

    function iconNameFor(app) {
        return root.desktopEntryFor(app)?.icon || app?.icon || "applications-system";
    }

    function iconPathFor(app) {
        return NoonUtils.iconPath(root.iconNameFor(app)) ?? "";
    }

    function searchTextFor(app) {
        const entry = root.desktopEntryFor(app);
        const values = [entry?.name, entry?.description, app?.name, app?.id, app?.comment];
        const categories = root.categoriesFor(app);
        for (let i = 0; i < categories.length; i++)
            values.push(categories[i]);
        return values.filter(Boolean).join(" ").toLowerCase();
    }

    function isSelected(app) {
        return String(app?.id ?? "") === String(root.selectedId);
    }

    function categoryIcon(category) {
        const icons = {
            "Internet": "public",
            "Media": "play_arrow",
            "Documents": "description",
            "Development": "code",
            "System": "tune"
        };
        return icons[category] ?? "category";
    }

    Component.onCompleted: searchField.forceActiveFocus()

    onVisibleChanged: if (!visible)
        root.destroy()

    Shortcut {
        sequences: ["/"]
        onActivated: {
            searchField.forceActiveFocus();
            searchField.selectAll();
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        StyledRect {
            implicitWidth: 80
            Layout.rightMargin: Padding.normal
            Layout.fillHeight: true
            color: Colors.colLayer1

            StyledListView {
                id: rail
                hint: true
                hinter.color: Colors.colLayer1
                anchors.fill: parent
                model: root.categories
                clip: true
                spacing: Padding.small
                radius: Rounding.normal
                highlightFollowsCurrentItem: false
                highlight: this.highlighter
                delegate: NavigationRailButton {
                    required property var modelData
                    required property int index
                    highlightColor: "transparent"
                    highlightColorHover: "transparent"
                    highlightColorActive: "transparent"

                    anchors.horizontalCenter: parent?.horizontalCenter
                    implicitWidth: 60
                    fontSize: Fonts.sizes.verysmall
                    toggled: root.currentCategory === modelData
                    buttonIcon: modelData === "All" ? "apps" : root.categoryIcon(modelData)
                    buttonText: modelData
                    onClicked: {
                        rail.currentIndex = this.index;
                        root.currentCategory = modelData;
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: Padding.huge
            spacing: Padding.veryhuge

            PageHeader {
                title: root.windowTitle
                subTitle: root.subtitle
            }

            StyledRect {
                Layout.fillWidth: true
                implicitHeight: 55
                color: Colors.colLayer1
                radius: Rounding.huge

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Padding.huge
                    anchors.rightMargin: Padding.huge
                    spacing: Padding.normal

                    MaterialShapeWrappedSymbol {
                        text: "search"
                        _shape: "Cookie12Sided"
                        iconSize: 18
                        fill: 1
                    }

                    StyledTextField {
                        id: searchField

                        background: null
                        Layout.fillWidth: true
                        placeholderText: "Search apps"
                        text: root.query
                        onTextChanged: root.query = text
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                StyledListView {
                    id: appsList
                    anchors.fill: parent
                    clip: true
                    hint: true
                    hinter.color: Colors.colLayer0
                    spacing: Padding.tiny
                    _model: root.filteredApps

                    delegate: RippleButton {
                        required property var modelData
                        required property int index

                        width: ListView.view.width
                        implicitHeight: 72
                        buttonRadius: Rounding.tiny
                        topRadius: index === 0 ? Rounding.verylarge : Rounding.tiny
                        bottomRadius: index === appsList.count - 1 ? Rounding.verylarge : Rounding.tiny
                        colBackground: Colors.colLayer2
                        colBackgroundHover: Colors.colLayer3Hover
                        colBackgroundToggled: Colors.colPrimaryContainer
                        colBackgroundToggledHover: Colors.colPrimaryContainerHover
                        releaseAction: () => root.pick(modelData)

                        contentItem: RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: Padding.huge
                                rightMargin: Padding.huge
                                margins: Padding.small
                            }
                            spacing: Padding.huge

                            StyledIconImage {
                                implicitSize: 45
                                colorize: false
                                source: root.iconPathFor(modelData)
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    truncate: true
                                    text: root.displayName(modelData)
                                    color: Colors.colOnLayer2
                                    font: Fonts.request("main", "small", {
                                        "weight": 600
                                    })
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    truncate: true
                                    visible: text !== ""
                                    text: root.displayComment(modelData)
                                    color: Colors.colSubtext
                                    font: Fonts.request("main", "verysmall")
                                }
                            }

                            Symbol {
                                Layout.alignment: Qt.AlignVCenter
                                visible: root.isSelected(modelData)
                                icon: "check"
                                iconSize: 18
                                color: Colors.colPrimary
                            }
                        }
                    }
                }

                PagePlaceholder {
                    shown: root.filteredApps.length === 0 && !root.loading
                    title: root.query ? "No matching apps" : "No apps available"
                    description: root.query ? "Try a different name or category." : "System applications will appear here."
                    icon: root.query ? "search_off" : "apps"
                    shape: MaterialShape.Shape.Ghostish
                }

                MaterialLoadingIndicator {
                    anchors.centerIn: parent
                    z: 2
                    visible: root.loading
                    loading: root.loading
                    implicitSize: 48
                }
            }
        }
    }
}

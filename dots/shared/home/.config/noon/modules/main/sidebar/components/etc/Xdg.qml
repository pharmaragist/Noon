import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.common
import qs.common.widgets
import "."

SidebarItemContainer {
    id: root

    readonly property var categories: {
        const query = root.searchQuery.trim().toLowerCase();
        const all = XdgService.snapshot.categories ?? [];
        const out = [];
        for (let i = 0; i < all.length; i++) {
            const category = all[i];
            const apps = category.apps ?? [];
            const names = apps.map(app => root.displayName(app)).join(" ").toLowerCase();
            const haystack = [category.label ?? "", category.group ?? "", category.default ?? "", names].join(" ").toLowerCase();
            if (query && !haystack.includes(query))
                continue;
            const item = {};
            for (const key in category)
                item[key] = category[key];
            out.push(item);
        }
        for (let i = 0; i < out.length; i++) {
            const previous = out[i - 1];
            const next = out[i + 1];
            out[i].sectionFirst = !previous || previous.group !== out[i].group;
            out[i].sectionLast = !next || next.group !== out[i].group;
        }
        return out;
    }

    function desktopEntryFor(app) {
        const id = String(app?.id ?? "");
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

    component ToolButton: RippleButtonWithIcon {
        property string toolTipText: ""
        property var toolAction: null

        implicitWidth: 34
        implicitHeight: 34
        buttonRadius: Rounding.full
        colBackground: Colors.colLayer2
        iconSize: 18

        MouseArea {
            id: toolHoverArea

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
        }

        releaseAction: () => {
            if (toolAction)
                toolAction();
        }

        StyledToolTip {
            content: toolTipText
            alternativeVisibleCondition: toolHoverArea.containsMouse
            bg.bouncy: false
        }
    }

    component AppIconShape: MaterialShape {
        id: iconShape

        property var app: null
        property string appShapeName: "Ghostish"

        implicitSize: 45
        _shape: iconShape.appShapeName
        color: Colors.methods.transparentize(Colors.colPrimary, 0.86)

        StyledIconImage {
            anchors.centerIn: parent
            implicitSize: 22
            colorize: false
            source: root.iconNameFor(iconShape.app)
        }
    }

    component CategoryRow: StyledRect {
        id: row

        property var category: null

        color: rowHoverArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer1
        radius: 0
        topRadius: category?.sectionFirst ? Rounding.verylarge : 0
        bottomRadius: category?.sectionLast ? Rounding.verylarge : 0
        implicitHeight: 72
        function execute() {
            const category = row.category;
            if (!category)
                return;
            root.dismiss();
            NoonUtils.spawnApp("appPicker", {
                "windowTitle": "Choose default",
                "subtitle": category.label ?? "",
                "apps": category.apps ?? [],
                "selectedId": category.default ?? "",
                "loading": XdgService.busy,
                "pickedCallback": app => XdgService.setDefault(category.id, app.id)
            });
        }

        MouseArea {
            id: rowHoverArea
            z: 0
            anchors.fill: parent
            hoverEnabled: true
            onClicked: row.execute()
        }

        RowLayout {
            anchors {
                fill: parent
                margins: Padding.small
                leftMargin: Padding.huge
                rightMargin: Padding.huge
            }
            spacing: Padding.huge

            AppIconShape {
                Layout.alignment: Qt.AlignVCenter
                app: XdgService.defaultApp(category)
                appShapeName: category?.shape ?? "Ghostish"
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Padding.tiny

                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    text: category?.label ?? ""
                    color: Colors.colOnSurface
                    font: Fonts.request("main", "normal", {
                        "weight": 600
                    })
                }

                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    text: {
                        const app = XdgService.defaultApp(category);
                        return app ? root.displayName(app) : XdgService.defaultName(category);
                    }
                    color: Colors.colSubtext
                    font: Fonts.request("main", "verysmall")
                }
            }

            ToolButton {
                id: mainButton
                z: 1
                Layout.alignment: Qt.AlignVCenter
                materialIcon: "add"
                toolTipText: "Choose default for " + (category?.label ?? "")
                toolAction: () => row.execute()
            }
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: Padding.large
        }
        spacing: Padding.normal
        PageHeader {
            title: "Default Apps"
            sideButton {
                materialIcon: "refresh"
                releaseAction: () => XdgService.refresh()
            }
        }

        StyledListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.categories
            clip: true
            hint: true
            hinter.color: Colors.colLayer0
            spacing: Padding.tiny
            radius: Rounding.normal
            section.property: "group"
            section.criteria: ViewSection.FullString

            section.delegate: Item {
                width: ListView.view.width
                height: 40

                StyledText {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        leftMargin: Padding.huge
                        bottomMargin: Padding.large
                    }
                    truncate: true
                    text: section.toUpperCase()
                    color: Colors.colSubtext
                    font: Fonts.request("main", "small", {
                        "weight": 600,
                        "letterSpacing": 0.8
                    })
                }
            }

            delegate: CategoryRow {
                required property var modelData

                width: list.width
                category: modelData
            }
        }
    }

    PagePlaceholder {
        shown: root.categories.length === 0 && !XdgService.busy
        title: root.searchQuery ? "No matches" : "Reading system apps…"
        description: root.searchQuery ? "Try a different category or application name." : "XDG application data will appear here."
        icon: root.searchQuery ? "search_off" : "apps"
        shape: MaterialShape.Shape.Ghostish
    }

    MaterialLoadingIndicator {
        anchors.centerIn: parent
        z: 2
        visible: XdgService.busy
        loading: XdgService.busy
        implicitSize: 48
    }
}

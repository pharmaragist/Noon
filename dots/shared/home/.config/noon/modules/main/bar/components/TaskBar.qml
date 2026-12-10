import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland

import qs.services
import qs.common
import qs.common.widgets

BarGroup {
    id: root
    readonly property real _size: Math.round(barSize * 0.8)
    implicitWidth: Math.max(listView.contentWidth + Padding.silly, 400)
    implicitHeight: Math.max(listView.contentHeight + Padding.silly, 400)

    ListView {
        id: listView
        spacing: 4
        orientation: root.vertical ? ListView.Vertical : ListView.Horizontal
        anchors.centerIn: parent
        width: root.vertical ? parent.width : Math.min(Math.max(contentWidth, 0), parent.width)
        height: root.vertical ? Math.min(Math.max(contentHeight, 0), parent.height) : parent.height
        clip: true

        model: ScriptModel {
            values: {
                const pinned = (Mem.states?.favorites?.apps ?? []).map(app => app?.appId).filter(Boolean);
                const allToplevels = (ToplevelManager.toplevels?.values ?? []).filter(t => t?.appId);

                const values = [];
                const pinnedSet = new Set();

                for (const appId of pinned) {
                    const id = appId.toLowerCase();
                    if (pinnedSet.has(id))
                        continue;
                    pinnedSet.add(id);
                    values.push({
                        appId: id,
                        pinned: true,
                        toplevels: allToplevels.filter(t => t.appId.toLowerCase() === id)
                    });
                }

                const unpinnedApps = allToplevels.filter(t => !pinnedSet.has(t.appId.toLowerCase()));

                if (pinnedSet.size > 0 && unpinnedApps.length > 0) {
                    values.push({
                        appId: "SEPARATOR",
                        pinned: false,
                        toplevels: []
                    });
                }

                const seen = new Set();
                for (const toplevel of unpinnedApps) {
                    const id = toplevel.appId.toLowerCase();
                    if (!seen.has(id)) {
                        seen.add(id);
                        values.push({
                            appId: id,
                            pinned: false,
                            toplevels: unpinnedApps.filter(t => t.appId.toLowerCase() === id)
                        });
                    }
                }

                return values;
            }
        }

        delegate: DelegateChooser {
            role: "appId"

            DelegateChoice {
                roleValue: "SEPARATOR"
                Item {
                    implicitWidth: root.vertical ? listView.width : 9
                    implicitHeight: root.vertical ? 9 : listView.height

                    StyledRect {
                        anchors.centerIn: parent
                        width: root.vertical ? Math.max(parent.width - 16, 0) : 1
                        height: root.vertical ? 1 : Math.max(parent.height - 16, 0)
                        radius: Rounding.full
                        color: Colors.colOutline
                    }
                }
            }

            DelegateChoice {
                RippleButton {
                    id: rippleRoot

                    required property var modelData
                    property var appToplevel: modelData

                    colBackground: appIsActive ? colBackgroundHover : "transparent"
                    anchors.horizontalCenter: root.vertical ? parent?.horizontalCenter : undefined
                    anchors.verticalCenter: root.vertical ? undefined : parent?.verticalCenter
                    implicitWidth: root._size
                    implicitHeight: root._size
                    buttonRadius: Rounding.normal
                    padding: 0
                    topPadding: 0
                    bottomPadding: 0
                    leftPadding: 0
                    rightPadding: 0

                    property int lastFocused: -1
                    readonly property real iconSize: root._size * 3 / 4
                    readonly property bool appIsActive: appToplevel.toplevels.some(t => t.activated === true)
                    readonly property var desktopEntry: DesktopEntries?.byId(appToplevel.appId)

                    MouseArea {
                        id: mouseArea
                        enabled: appToplevel.toplevels.length > 0
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        onEntered: {
                            if (lastFocused < 0 || lastFocused >= appToplevel.toplevels.length) {
                                lastFocused = appToplevel.toplevels.length - 1;
                            }
                        }
                    }

                    StyledToolTip {
                        content: rippleRoot?.desktopEntry?.name ?? ""
                        extraVisibleCondition: parent.hovered && content !== ""
                    }

                    onClicked: {
                        const toplevels = appToplevel.toplevels;
                        if (toplevels.length === 0) {
                            rippleRoot.desktopEntry?.execute();
                            lastFocused = -1;
                            return;
                        }
                        if (lastFocused < 0 || lastFocused >= toplevels.length) {
                            lastFocused = 0;
                        }
                        toplevels[lastFocused].activate();
                        lastFocused = (lastFocused + 1) % toplevels.length;
                    }

                    middleClickAction: () => {
                        rippleRoot.desktopEntry?.execute();
                    }

                    contentItem: Item {
                        StyledIconImage {
                            id: icon
                            anchors.centerIn: parent
                            source: NoonUtils.iconPath(AppSearch.guessIcon(appToplevel.appId))
                            implicitSize: rippleRoot.iconSize
                        }

                        GridLayout {
                            rowSpacing: 2
                            columnSpacing: 2
                            columns: root.vertical ? 1 : 3
                            rows: root.vertical ? 3 : 1
                            anchors {
                                right: root.position === "right" ? parent.right : undefined
                                rightMargin: -2
                                left: root.position === "left" ? parent.left : undefined
                                leftMargin: -2
                                verticalCenter: root.vertical ? parent.verticalCenter : undefined
                                bottom: root.vertical ? undefined : parent.bottom
                                bottomMargin: -2
                                horizontalCenter: root.vertical ? undefined : parent.horizontalCenter
                            }

                            Repeater {
                                model: Math.min(appToplevel.toplevels.length, 3)
                                delegate: StyledRect {
                                    required property int index
                                    readonly property int count: appToplevel.toplevels.length
                                    readonly property real barLength: count <= 3 ? ((root.vertical ? icon.height : icon.width) - Padding.small) / count : 2
                                    radius: Rounding.full
                                    implicitWidth: root.vertical ? 4 : barLength
                                    implicitHeight: root.vertical ? barLength : 4
                                    color: appIsActive ? Colors.colPrimary : Colors.colSurfaceContainerHighest
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

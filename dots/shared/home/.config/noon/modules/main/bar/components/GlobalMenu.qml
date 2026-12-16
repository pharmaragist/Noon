import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.data
import qs.common
import qs.common.widgets

BarGroup {
    id: root

    readonly property var activeWin: ToplevelManager.activeToplevel
    readonly property string appId: activeWin?.appId ?? ""
    property var topItems: []
    property int openIndex: -1
    property var openMenuItem: null
    property Item openAnchorItem: null
    property var activeSubItems: []
    property bool pushingSub: false

    readonly property var fallbackItems: [
        {
            type: "standard",
            label: activeWin?.maximized ? "Unmaximize" : "Maximize",
            winAction: () => { if (activeWin) activeWin.maximized = !activeWin.maximized; }
        },
        {
            type: "standard",
            label: activeWin?.fullscreen ? "Exit Fullscreen" : "Fullscreen",
            winAction: () => { if (activeWin) activeWin.fullscreen = !activeWin.fullscreen; }
        },
        {
            type: "standard",
            label: "Minimize",
            winAction: () => { if (activeWin) activeWin.minimized = true; }
        },
        { type: "separator" },
        {
            type: "standard",
            label: "Close",
            winAction: () => { if (activeWin) activeWin.close(); }
        }
    ]

    readonly property var barItems: vertical
        ? [{ type: "standard", label: "Menu", isVerticalRoot: true, isFallback: topItems.length === 0 }]
        : (topItems.length > 0 ? topItems : [{
            type: "standard",
            label: appId.length > 0 ? appId.split(".").pop() : "Desktop",
            hasSubmenu: true,
            isFallback: true
        }])

    implicitWidth: vertical ? (barSize > 0 ? barSize - padding * 2 : 36) : layout.implicitWidth + padding * 2
    implicitHeight: vertical ? layout.implicitHeight + padding * 2 : (barSize > 0 ? barSize - padding * 2 : 32)
    animationDuration: 80

    onAppIdChanged: {
        closeMenu();
        topItems = [];
        debounce.restart();
    }

    function sendCmd(obj) {
        if (!worker.running)
            worker.running = true;
        worker.write(JSON.stringify(obj) + "\n");
    }

    Timer {
        id: debounce
        interval: 50
        onTriggered: {
            if (root.appId.length > 0)
                root.sendCmd({ cmd: "list", app: root.appId });
        }
    }

    Process {
        id: worker
        running: true
        stdinEnabled: true
        command: [Paths.scripts.globalMenuBridge]
        onRunningChanged: {
            if (!running)
                running = true;
        }
        stdout: SplitParser {
            onRead: line => {
                try {
                    const msg = JSON.parse(line);
                    if (msg.cmd === "list" && msg.app === root.appId) {
                        root.topItems = (msg.items ?? []).filter(i => i.type !== "separator" && (i.label?.length ?? 0) > 0);
                    } else if (msg.cmd === "sub" && root.openMenuItem) {
                        if (root.pushingSub && popupLoader.item) {
                            root.pushingSub = false;
                            if ((msg.items?.length ?? 0) > 0)
                                popupLoader.item.submenuStack = popupLoader.item.submenuStack.concat([msg.items]);
                        } else {
                            root.activeSubItems = msg.items ?? [];
                        }
                    }
                } catch (e) {}
            }
        }
    }

    function toggleMenu(menuItem, index, anchorItem) {
        if (openIndex === index && popupLoader.active) {
            closeMenu();
            return;
        }
        if (menuItem.isFallback && !activeWin)
            return;
        openIndex = index;
        openMenuItem = menuItem;
        openAnchorItem = anchorItem;
        pushingSub = false;
        if (popupLoader.item)
            popupLoader.item.submenuStack = [];
        if (menuItem.isVerticalRoot) {
            activeSubItems = topItems.length > 0 ? topItems : fallbackItems;
        } else if (menuItem.isFallback) {
            activeSubItems = fallbackItems;
        } else if ((menuItem.children?.length ?? 0) > 0) {
            activeSubItems = menuItem.children;
        } else {
            activeSubItems = [];
            sendCmd({ cmd: "sub", app: appId, path: menuItem.path });
        }
        popupLoader.active = true;
    }

    function closeMenu() {
        popupLoader.active = false;
        openIndex = -1;
        openMenuItem = null;
        openAnchorItem = null;
        activeSubItems = [];
        pushingSub = false;
    }

    GridLayout {
        id: layout
        anchors.centerIn: parent
        columns: root.vertical ? 1 : root.barItems.length
        rows: root.vertical ? root.barItems.length : 1
        columnSpacing: 2
        rowSpacing: 2

        Repeater {
            model: root.barItems

            delegate: MouseArea {
                id: menuBtn
                required property var modelData
                required property int index
                readonly property bool isOpen: root.openIndex === index && popupLoader.active

                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                implicitWidth: root.vertical ? Math.max(28, root.barSize - root.padding * 4) : btnText.implicitWidth + 16
                implicitHeight: root.vertical ? Math.max(28, root.barSize - root.padding * 4) : Math.max(24, root.barSize - root.padding * 4)

                onPressed: root.toggleMenu(modelData, index, menuBtn)
                onEntered: {
                    if (popupLoader.active && root.openIndex !== index)
                        root.toggleMenu(modelData, index, menuBtn);
                }

                StyledRect {
                    anchors.fill: parent
                    radius: Rounding.normal
                    color: menuBtn.isOpen
                        ? Colors.colPrimaryContainer
                        : (menuBtn.containsMouse ? Colors.colSurfaceContainerHigh : "transparent")

                    StyledText {
                        id: btnText
                        anchors.centerIn: parent
                        text: root.vertical ? "☰" : (menuBtn.modelData?.label ?? "")
                        color: menuBtn.isOpen ? Colors.colOnPrimaryContainer : Colors.colOnSurface
                        font.pixelSize: root.vertical ? 24 : 12
                        font.weight: menuBtn.isOpen ? Font.Medium : Font.Normal
                    }
                }

                PopupToolTip {
                    extraVisibleCondition: root.vertical && menuBtn.containsMouse && !popupLoader.active
                    alternativeVisibleCondition: extraVisibleCondition
                    text: root.appId.length > 0 ? root.appId.split(".").pop() : "Menu"
                    anchorEdges: {
                        const pairs = { "top": "Bottom", "bottom": "Top", "left": "Right", "right": "Left" };
                        return Edges[pairs[BarData.position]] ?? Edges.Right;
                    }
                }
            }
        }
    }

    Loader {
        id: popupLoader
        active: false
        sourceComponent: PopupWindow {
            id: menuPopup
            visible: true
            color: "transparent"
            implicitWidth: Math.min(300, Math.max(190, menuCol.implicitWidth + 16))
            implicitHeight: menuCol.implicitHeight + 16

            property var submenuStack: []
            readonly property var activeItems: submenuStack.length > 0
                ? submenuStack[submenuStack.length - 1]
                : root.activeSubItems

            anchor {
                item: root.openAnchorItem
                edges: {
                    switch (BarData.position) {
                    case "bottom": return Edges.Top | Edges.Left;
                    case "left": return Edges.Right | Edges.Top;
                    case "right": return Edges.Left | Edges.Top;
                    default: return Edges.Bottom | Edges.Left;
                    }
                }
                gravity: {
                    switch (BarData.position) {
                    case "bottom": return Edges.Top | Edges.Right;
                    case "left": return Edges.Right | Edges.Bottom;
                    case "right": return Edges.Left | Edges.Bottom;
                    default: return Edges.Bottom | Edges.Right;
                    }
                }
            }

            onVisibleChanged: {
                if (!visible)
                    root.closeMenu();
            }

            StyledRect {
                anchors.fill: parent
                radius: Rounding.large
                color: Colors.colSurfaceContainerHigh
                border.width: 1
                border.color: Colors.colOutlineVariant

                ColumnLayout {
                    id: menuCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 2

                    MouseArea {
                        visible: menuPopup.submenuStack.length > 0
                        Layout.fillWidth: true
                        implicitHeight: 30
                        hoverEnabled: true
                        onPressed: menuPopup.submenuStack = menuPopup.submenuStack.slice(0, -1)

                        StyledRect {
                            anchors.fill: parent
                            radius: Rounding.normal
                            color: parent.containsMouse ? Colors.colSurfaceContainerHighest : "transparent"

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                text: "← Back"
                                color: Colors.colPrimary
                                font.pixelSize: 12
                            }
                        }
                    }

                    Repeater {
                        model: menuPopup.activeItems

                        delegate: Item {
                            id: entryWrapper
                            required property var modelData
                            readonly property bool isSep: modelData?.type === "separator"
                            readonly property bool isSub: (modelData?.hasSubmenu ?? false)
                                || ((modelData?.children?.length ?? 0) > 0)
                                || (root.vertical && menuPopup.submenuStack.length === 0 && root.topItems.length > 0)

                            Layout.fillWidth: true
                            implicitHeight: isSep ? 9 : 30

                            Rectangle {
                                visible: entryWrapper.isSep
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.margins: 6
                                height: 1
                                color: Colors.colOutlineVariant
                            }

                            MouseArea {
                                id: entryMouse
                                visible: !entryWrapper.isSep
                                anchors.fill: parent
                                enabled: entryWrapper.modelData?.enabled !== false
                                hoverEnabled: true
                                onClicked: {
                                    const item = entryWrapper.modelData;
                                    if (!item)
                                        return;
                                    if (item.winAction) {
                                        item.winAction();
                                        root.closeMenu();
                                    } else if (entryWrapper.isSub) {
                                        if ((item.children?.length ?? 0) > 0) {
                                            menuPopup.submenuStack = menuPopup.submenuStack.concat([item.children]);
                                        } else {
                                            root.pushingSub = true;
                                            root.sendCmd({ cmd: "sub", app: root.appId, path: item.path });
                                        }
                                    } else {
                                        root.sendCmd({ cmd: "act", app: root.appId, path: item.path });
                                        root.closeMenu();
                                    }
                                }

                                StyledRect {
                                    anchors.fill: parent
                                    radius: Rounding.normal
                                    opacity: entryWrapper.modelData?.enabled !== false ? 1.0 : 0.45
                                    color: entryMouse.containsMouse ? Colors.colSecondaryContainer : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 8

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: entryWrapper.modelData?.label ?? ""
                                            color: entryMouse.containsMouse ? Colors.colOnSecondaryContainer : Colors.colOnSurface
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                        }

                                        StyledText {
                                            visible: entryWrapper.isSub
                                            text: "›"
                                            color: Colors.colOnSurfaceVariant
                                            font.pixelSize: 13
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

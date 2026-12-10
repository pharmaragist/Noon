import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services
import qs.data

Item {
    id: root

    required property var panel
    required property var content
    required property string selectedCategory
    required property var colors
    readonly property alias hovered: hoverArea.containsMouse

    property alias radius: bg.radius
    property alias color: bg.color

    readonly property bool sleek: !Mem.options.sidebar.navRail.showNavTitles
    readonly property string mode: {
        const dbMode = SidebarData?._get(selectedCategory)?.navRailMode ?? "";
        if (dbMode?.length > 0)
            return dbMode;
        else if (Mem.options.sidebar.navRail.style === "sidebar")
            return Mem.options.sidebar.appearance?.style;
        else
            return Mem.options.sidebar.navRail.style;
    }
    implicitWidth: Sizes.sidebar.bar
    Layout.fillHeight: true

    signal showContextMenu(string category, int globalX, int globalY)

    HoverHandler {
        id: hoverArea
        z: 999999
        anchors.fill: parent
    }

    StyledRect {
        id: stealthPill
        z: 99999
        anchors.centerIn: parent
        color: root.colors.colPrimaryContainer
        radius: Rounding.full
        implicitWidth: catName.implicitHeight + Padding.small * 2
        implicitHeight: catName.implicitWidth + Padding.massive * 2
        opacity: show ? 1 : 0
        readonly property bool show: SidebarData?.isStealth(root.selectedCategory) || panel.immersed

        RowLayout {
            id: catName
            anchors.centerIn: parent
            rotation: -90
            spacing: Padding.huge

            Symbol {
                icon: SidebarData.getIcon(root.selectedCategory)
                iconSize: 24
                color: root.colors.colOnPrimaryContainer
            }
            // REMIX
            StyledText {
                text: show ? root.selectedCategory : ""
                font: Fonts.request("banner", "large", {
                })
                color: root.colors.colOnPrimaryContainer
            }
        }
    }

    RoundCorner {
        id: c1

        visible: bg.state === "concave"
        corner: panel.rightMode ? RoundCorner.BottomRight : RoundCorner.BottomLeft
        color: bg.color
        size: root?.panel?.rounding

        anchors.left: panel.rightMode ? undefined : bg.right
        anchors.right: panel.rightMode ? bg.left : undefined
        anchors.bottom: bg.bottom
    }

    RoundCorner {
        corner: panel.rightMode ? RoundCorner.TopRight : RoundCorner.TopLeft

        visible: c1.visible
        color: c1.color
        size: c1.size
        anchors.left: panel.rightMode ? undefined : bg.right
        anchors.right: panel.rightMode ? bg.left : undefined

        anchors.top: bg.top
    }

    StyledRect {
        id: bg
        clip: true
        radius: 0
        anchors.fill: parent
        color: root.colors.colLayer1
        state: root.mode
        states: [
            State {
                name: "sharp"
            },
            State {
                name: "concave"
            },
            State {
                name: "clear"
                PropertyChanges {
                    target: bg

                    color: colors.colLayer0
                }
            },
            State {
                name: "float"
                PropertyChanges {
                    target: bg

                    anchors.margins: Padding.tiny
                    radius: Rounding.large
                }
            },
            State {
                name: "convex"
                PropertyChanges {
                    target: bg

                    leftRadius: panel.rightMode ? panel.rounding : 0
                    rightRadius: !panel.rightMode ? panel.rounding : 0
                }
            }
        ]

        Item {
            z: 1
            anchors.fill: parent
            opacity: !stealthPill.show ? 1 : 0

            Behavior on opacity {
                Anim {
                    duration: 100
                }
            }

            ButtonGroup {
                id: panelOptions
                visible: !!root.selectedCategory
                vertical: true

                anchors {
                    top: parent.top
                    topMargin: Padding.huge
                    horizontalCenter: parent.horizontalCenter
                }

                Repeater {
                    model: ScriptModel {
                        values: [
                            {
                                toggled: panel.pinned,
                                icon: "push_pin",
                                action: () => {
                                    panel.pinned = !panel.pinned;
                                }
                            },
                            {
                                toggled: panel.expanded,
                                visible: (SidebarData.isExpandable(root.selectedCategory) ?? true),
                                icon: panel.expanded ? "collapse_content" : "expand_content",
                                action: () => {
                                    panel.expanded = !panel.expanded;
                                }
                            },
                            {
                                visible: SidebarData.isImmersive(root.selectedCategory),
                                icon: "vrpano",
                                toggled: root.panel.immersed,
                                action: () => {
                                    root.panel.immersed = !root.panel.immersed;
                                }
                            },
                            {
                                visible: root.selectedCategory === "Beats",
                                icon: "close",
                                action: () => {
                                    BeatsService.player?.stop();
                                }
                            }
                        ].filter(i => (i.visible ?? true))
                    }
                    GroupButtonWithIcon {
                        required property var modelData
                        colors: root.colors
                        baseSize: 40
                        buttonRadius: Rounding.normal
                        toggled: modelData?.toggled ?? false
                        materialIcon: modelData?.icon ?? ""
                        downAction: () => modelData?.action() ?? null
                    }
                }
            }

            StyledRect {
                anchors.top: panelOptions.bottom
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.topMargin: Padding.normal
                clip: true
                color: "transparent"
                radius: Rounding.small

                ListView {
                    id: navRailList

                    clip: true
                    width: parent.width
                    height: Math.min(contentHeight + topMargin + bottomMargin, parent.height)
                    anchors.centerIn: parent
                    spacing: sleek ? 0 : Padding.verylarge
                    model: SidebarData.enabledCategories
                    currentIndex: SidebarData.enabledCategories.indexOf(root.selectedCategory)
                    interactive: height === parent.height
                    displayMarginBeginning: topMargin
                    displayMarginEnd: bottomMargin

                    topMargin: Padding.normal
                    bottomMargin: panelOptions.implicitHeight + Padding.normal

                    highlightFollowsCurrentItem: false
                    highlight: NavigationRailHighlight {
                        rightMode: Globals.main.sidebar.rightMode
                        target: navRailList
                        style: Mem.options.sidebar.navRail.indicatorStyle
                        colors: root.colors
                    }
                    delegate: NavigationRailButton {
                        id: navButton
                        required property int index
                        required property string modelData

                        expanded: true
                        fontSize: 9
                        showText: !root.sleek
                        anchors.horizontalCenter: parent.horizontalCenter
                        implicitWidth: baseSize
                        baseSize: Math.round(navRailList.width * 0.6)
                        toggled: root.selectedCategory === modelData
                        buttonIcon: SidebarData?.getIcon(modelData, toggled ?? false)
                        buttonText: modelData || ""
                        highlightColor: "transparent"
                        highlightColorHover: index === navRailList?.currentIndex ? "transparent" : root.colors.colLayer2Hover
                        highlightColorActive: "transparent"
                        itemColorActive: root.colors.colOnSecondaryContainer

                        MouseArea {
                            id: eventArea
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            propagateComposedEvents: true
                            onClicked: event => {
                                NoonUtils.playSound("message");
                                if (event.button === Qt.LeftButton)
                                    content.changeContent(modelData);
                                else if (event.button === Qt.RightButton) {
                                    var pos = eventArea.mapToItem(null, event.x, event.y);
                                    root.showContextMenu(modelData, pos.x, pos.y);
                                }
                            }
                        }

                        StyledToolTip {
                            content: modelData
                            extraVisibleCondition: root.sleek && selectedCategory !== ""
                        }

                        DragHandler {
                            acceptedButtons: Qt.LeftButton
                            xAxis.enabled: true
                            yAxis.enabled: false
                            onActiveChanged: Globals.main.sidebar.detach(modelData)
                        }
                    }
                }
            }
        }
    }
    StyledRect {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: Mem.options.sidebar.navRail.reverse ^ panel.rightMode ? parent.left : undefined
        anchors.right: Mem.options.sidebar.navRail.reverse ^ !panel.rightMode ? parent.right : undefined

        color: root.colors.colLayer2
        implicitWidth: 1
        opacity: (!panel.show || bg.state !== "sharp") ? 0 : 1
    }
}

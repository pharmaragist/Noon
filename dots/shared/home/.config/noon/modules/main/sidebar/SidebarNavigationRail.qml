import QtQuick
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
    readonly property bool hovered: hoverArea.hovered
    property alias radius: bg.radius
    property alias color: bg.color
    readonly property int cornerRadius: Rounding.verylarge
    readonly property bool sleek: !Mem.options.sidebar.navRail.showNavTitles
    readonly property bool dividerLeft: Mem.options.sidebar.navRail.reverse !== panel.rightMode
    readonly property string mode: {
        const dbMode = SidebarData?._get(selectedCategory)?.navRailMode ?? "";
        if (dbMode.length > 0)
            return dbMode;
        if (Mem.options.sidebar.navRail.style === "sidebar")
            return Mem.options.sidebar.appearance?.style ?? "";
        return Mem.options.sidebar.navRail.style;
    }
    readonly property var options: ({
            pin: {
                icon: () => "push_pin",
                toggled: () => panel.pinned,
                action: () => panel.pinned = !panel.pinned
            },
            expand: {
                icon: () => panel.expanded ? "collapse_content" : "expand_content",
                toggled: () => panel.expanded,
                visible: () => SidebarData.isExpandable(selectedCategory) ?? true,
                action: () => panel.expanded = !panel.expanded
            },
            immerse: {
                icon: () => "vrpano",
                toggled: () => panel.immersed,
                visible: () => SidebarData.isImmersive(selectedCategory),
                action: () => panel.immersed = !panel.immersed
            },
            stop: {
                icon: () => "close",
                visible: () => selectedCategory === "Beats",
                action: () => BeatsService.player?.stop()
            }
        })
    readonly property var optionKeys: Object.keys(options).filter(k => options[k].visible?.() ?? true)

    signal showContextMenu(string category, int globalX, int globalY)

    implicitWidth: Sizes.sidebar.bar
    Layout.fillHeight: true

    HoverHandler {
        id: hoverArea
    }

    StyledRect {
        id: stealthPill

        readonly property bool show: SidebarData?.isStealth(root.selectedCategory) || panel.immersed

        z: 99999
        anchors.centerIn: parent
        color: root.colors.colPrimaryContainer
        radius: Rounding.full
        implicitWidth: catName.implicitHeight + Padding.small * 2
        implicitHeight: catName.implicitWidth + Padding.massive * 2
        opacity: show ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {
                duration: 100
            }
        }

        RowLayout {
            id: catName

            anchors.centerIn: parent
            rotation: -90
            spacing: Padding.huge

            Symbol {
                icon: SidebarData?.getIcon(root?.selectedCategory ?? "") ?? ""
                iconSize: 24
                color: root.colors.colOnPrimaryContainer
            }

            StyledText {
                text: stealthPill.show ? root.selectedCategory : ""
                font: Fonts.request("banner", "large", {})
                color: root.colors.colOnPrimaryContainer
            }
        }
    }

    Repeater {
        model: [false, true]

        RoundCorner {
            required property bool modelData

            visible: bg.state === "concave"
            color: bg.color
            size: root.cornerRadius
            corner: panel.rightMode ? (modelData ? RoundCorner.TopRight : RoundCorner.BottomRight) : (modelData ? RoundCorner.TopLeft : RoundCorner.BottomLeft)
            anchors.left: panel.rightMode ? undefined : bg.right
            anchors.right: panel.rightMode ? bg.left : undefined
            anchors.top: modelData ? bg.top : undefined
            anchors.bottom: modelData ? undefined : bg.bottom
        }
    }

    StyledRect {
        id: bg

        clip: true
        radius: 0
        anchors.fill: parent
        color: root.colors.colLayer1
        state: root.mode
        rightRadius: Rounding.huge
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
                    color: root.colors.colLayer0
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
                    leftRadius: root.panel.rightMode ? root.cornerRadius : 0
                    rightRadius: !root.panel.rightMode ? root.cornerRadius : 0
                }
            }
        ]

        Item {
            z: 1
            anchors.fill: parent
            opacity: stealthPill.show ? 0 : 1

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
                        values: root.optionKeys
                    }

                    GroupButtonWithIcon {
                        required property string modelData
                        readonly property var spec: root.options[modelData]

                        colors: root.colors
                        baseSize: 40
                        buttonRadius: Rounding.normal
                        toggled: spec.toggled?.() ?? false
                        materialIcon: spec.icon()
                        downAction: () => spec.action()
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
                    spacing: root.sleek ? 0 : Padding.verylarge
                    model: SidebarData.enabledCategories
                    currentIndex: SidebarData.enabledCategories.indexOf(root.selectedCategory)
                    interactive: height === parent.height
                    displayMarginBeginning: topMargin
                    displayMarginEnd: bottomMargin
                    topMargin: Padding.normal
                    bottomMargin: panelOptions.implicitHeight + Padding.normal

                    highlightFollowsCurrentItem: false
                    highlight: NavigationRailHighlight {
                        rightMode: root.panel.rightMode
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
                                if (event.button === Qt.LeftButton) {
                                    content.changeContent(modelData);
                                } else if (event.button === Qt.RightButton) {
                                    const pos = eventArea.mapToItem(null, event.x, event.y);
                                    root.showContextMenu(modelData, pos.x, pos.y);
                                }
                            }
                        }

                        StyledToolTip {
                            content: modelData
                            extraVisibleCondition: root.sleek && root.selectedCategory !== ""
                        }

                        DragHandler {
                            acceptedButtons: Qt.LeftButton
                            xAxis.enabled: true
                            yAxis.enabled: false
                            onActiveChanged: if (active)
                                root.panel.detach(modelData)
                        }
                    }
                }
            }
        }
    }

    StyledRect {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        x: root.dividerLeft ? 0 : parent.width - width
        color: root.colors.colLayer2
        implicitWidth: 1
        opacity: (!panel.show || bg.state !== "sharp") ? 0 : 1
    }
}

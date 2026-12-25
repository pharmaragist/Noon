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

    readonly property bool hovered: hoverArea?.hovered ?? false
    readonly property bool stealth: SidebarData?.isStealth(selectedCategory) || panel.immersed
    readonly property var optionKeys: Object.keys(options).filter(k => options[k].visible?.() ?? true)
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

    implicitWidth: Sizes.sidebar.bar
    Layout.fillHeight: true

    HoverHandler {
        id: hoverArea
        z: 99999
    }

    StyledRect {
        z: 2
        anchors.centerIn: parent
        color: root.colors.colPrimaryContainer
        radius: Rounding.full
        implicitWidth: catName.contentHeight + Padding.small * 2
        implicitHeight: catName.contentWidth + Padding.massive * 2
        opacity: root.stealth ? 1 : 0
        visible: opacity > 0

        StyledText {
            id: catName
            anchors.centerIn: parent
            rotation: -90
            text: root.stealth ? root.selectedCategory : ""
            font: Fonts.request("banner", "large", {})
            color: root.colors.colOnPrimaryContainer
        }
    }

    Item {
        z: 1
        anchors.fill: parent
        clip: true
        opacity: root.stealth ? 0 : 1
        enabled: opacity > 0
        visible: opacity > 0

        Behavior on opacity {
            Anim {}
        }

        ButtonGroup {
            id: panelOptions

            visible: !!root.selectedCategory
            vertical: true
            anchors {
                top: parent.top
                topMargin: Padding.huge
                horizontalCenter: parent?.horizontalCenter
            }

            Repeater {
                model: root.optionKeys

                GroupButtonWithIcon {
                    required property string modelData
                    readonly property var spec: root.options[modelData]

                    colors: root.colors
                    baseSize: 40
                    buttonRadius: Rounding.normal
                    toggled: spec.toggled?.() ?? false
                    materialIcon: spec.icon()
                    downAction: spec.action
                }
            }
        }

        Item {
            clip: true
            anchors {
                top: panelOptions.bottom
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                topMargin: Padding.normal
            }

            ListView {
                id: navRailList

                clip: true
                implicitWidth: parent.width
                implicitHeight: Math.min(contentHeight + topMargin + bottomMargin, parent.height)
                anchors.centerIn: parent
                spacing: 0
                model: SidebarData.enabledCategories
                currentIndex: model.indexOf(root.selectedCategory)
                interactive: height === parent.height

                displayMarginBeginning: topMargin
                topMargin: Padding.normal

                displayMarginEnd: bottomMargin
                bottomMargin: panelOptions.implicitHeight + Padding.normal

                highlightFollowsCurrentItem: false
                highlight: NavigationRailHighlight {
                    rightMode: root?.panel?.rightMode
                    target: navRailList
                    style: Mem.options.sidebar.navRail.indicatorStyle
                    colors: root.colors
                }

                delegate: Rectangle {
                    id: button
                    required property string modelData
                    readonly property bool toggled: root.selectedCategory === modelData

                    color: "transparent"
                    anchors.horizontalCenter: parent.horizontalCenter

                    implicitWidth: Math.round(navRailList.width * 0.6)
                    implicitHeight: 40

                    Symbol {
                        anchors.centerIn: parent
                        fill: button.toggled ? 1 : 0
                        icon: SidebarData?.getIcon(modelData, button.toggled)
                        iconSize: Math.round(button.implicitHeight / 2)
                        color: toggled ? root.colors.colOnLayer0 : root.colors.colOnSecondaryContainer
                    }

                    TapHandler {
                        onTapped: {
                            NoonUtils.playSound("message");
                            content.changeContent(modelData);
                        }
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

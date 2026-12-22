import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.common

ColumnLayout {
    id: root

    required property var tabButtonList
    required property var externalTrackedTab
    property var colors: Colors
    property color colIndicator: colors.colSecondary
    property bool centerTabBar: parent.width > 500
    property alias currentIndex: tabBar.currentIndex

    spacing: Padding.tiny
    Layout.fillWidth: !centerTabBar
    Layout.alignment: Qt.AlignHCenter
    implicitWidth: Math.max(tabBar.implicitWidth, 600)

    TabBar {
        id: tabBar

        Layout.fillWidth: true
        currentIndex: root.externalTrackedTab

        background: Item {
            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    if (event.angleDelta.y < 0)
                        tabBar.incrementCurrentIndex();
                    else if (event.angleDelta.y > 0)
                        tabBar.decrementCurrentIndex();
                }
            }
        }

        Repeater {
            model: root.tabButtonList

            delegate: SecondaryTabButton {
                selected: index === tabBar.currentIndex
                buttonText: modelData.name
                buttonIcon: modelData.icon
                minimumWidth: 160
                colors: root.colors
            }
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 3

        Rectangle {
            id: indicator

            readonly property var button: tabBar.count > 0 ? tabBar.itemAt(tabBar.currentIndex) : null
            readonly property real targetWidth: button?.tabContentWidth ?? 0
            readonly property real targetLeft: button ? button.x - tabBar.contentItem.contentX + (button.width - targetWidth) / 2 : 0

            x: Math.min(left.idx1, left.idx2)
            width: Math.max(right.idx1, right.idx2) - x
            height: parent.height
            radius: Rounding.full
            color: root.colIndicator

            AnimatedTabIndexPair {
                id: left
                index: indicator.targetLeft
            }
            AnimatedTabIndexPair {
                id: right
                index: indicator.targetLeft + indicator.targetWidth
            }
        }
    }
}

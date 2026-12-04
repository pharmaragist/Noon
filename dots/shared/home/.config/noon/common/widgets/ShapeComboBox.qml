import QtQuick.Controls.Material
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

ComboBox {
    id: root
    implicitHeight: 40
    implicitWidth: 40
    Material.theme: Material[Colors.mode]

    property string nameRole: "name"
    property string iconRole: "icon"
    property string triggerIcon: "palette"
    property string shape: "Cookie9Sided"
    readonly property alias shapeItem: shapeItem
    readonly property var currentItem: Array.isArray(model) && currentIndex >= 0 && currentIndex < model.length ? model[currentIndex] : null

    delegate: ItemDelegate {
        id: delegated
        width: ListView.view.width
        height: 45
        highlighted: root.highlightedIndex === index
        readonly property bool isSelected: index === root.currentIndex

        contentItem: RowLayout {
            anchors.centerIn: parent
            width: Math.min(implicitWidth, delegated.availableWidth)
            spacing: Padding.normal

            Symbol {
                text: delegated.isSelected ? "check" : (modelData[root.iconRole] ?? root.triggerIcon)
                font.pixelSize: 24
                color: delegated.highlighted ? Colors.m3.m3onPrimary : Colors.colOnSurface
                fill: delegated.highlighted ? 1 : 0
            }

            StyledText {
                Layout.fillWidth: true
                text: modelData[root.nameRole] ?? modelData
                font: Fonts.request("main", 14)
                truncate: true
                color: delegated.highlighted ? Colors.m3.m3onPrimary : Colors.colOnSurface
            }
        }

        background: Rectangle {
            color: delegated.highlighted ? Colors.m3.m3primary : "transparent"
            radius: Rounding.large
        }
    }

    contentItem: MaterialShapeWrappedSymbol {
        id: shapeItem
        anchors.fill: parent
        _shape: root.shape
        padding: 8
        iconSize: 22
        text: root.currentItem?.[root.iconRole] ?? root.triggerIcon
        fill: root.currentItem ? 1 : 0
        color: root.currentItem ? Colors.colPrimary : Colors.colSecondary
        colSymbol: root.currentItem ? Colors.colOnPrimary : Colors.colOnSecondary
    }

    background: Item {}

    MouseArea {
        anchors.fill: parent
        onClicked: root.popup.visible ? root.popup.close() : root.popup.open()
    }

    popup: Popup {
        id: popup
        padding: Padding.normal
        implicitWidth: Math.max(root.width * 5, 220)
        implicitHeight: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 300)
        x: (root.width - width) / 2
        y: -topPadding
        transformOrigin: Popup.Top
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        enter: Transition {
            ParallelAnimation {
                NumberAnimation {
                    property: "height"
                    from: 0
                    to: popup.implicitHeight
                    duration: 220
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 160
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    property: "scale"
                    from: 0.95
                    to: 1
                    duration: 220
                    easing.type: Easing.OutBack
                }
            }
        }

        exit: Transition {
            ParallelAnimation {
                NumberAnimation {
                    property: "opacity"
                    to: 0
                    duration: 140
                    easing.type: Easing.InCubic
                }
                NumberAnimation {
                    property: "scale"
                    to: 0.96
                    duration: 140
                    easing.type: Easing.InCubic
                }
            }
        }

        background: StyledRect {
            color: Colors.colLayer4
            radius: Rounding.verylarge
        }

        contentItem: StyledListView {
            clip: true
            hint: false
            radius: Rounding.large
            implicitHeight: contentHeight
            currentIndex: root.highlightedIndex
            spacing: Padding.tiny
            model: root.popup.visible ? root.delegateModel : []
        }
    }
}

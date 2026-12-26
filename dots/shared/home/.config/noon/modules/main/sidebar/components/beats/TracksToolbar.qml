import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

ColumnLayout {
    id: root

    property var colors: MediaPlayerService?.colors ?? Colors
    property string placeholderText: "Search"
    property var actions: []
    property bool drawerOpen: false
    property real drawerHeight: drawerSlot.childrenRect.height
    property alias text: inputArea.text
    property alias inputArea: inputArea
    default property alias drawerData: drawerSlot.data

    spacing: drawerOpen ? Padding.large : 0

    RowLayout {
        Layout.fillWidth: true
        spacing: Padding.normal

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 46
            radius: Rounding.full
            color: inputArea.activeFocus ? root.colors.colLayer2Hover : root.colors.colLayer2
            border.width: inputArea.activeFocus ? 1.5 : 0
            border.color: root.colors.colPrimary

            Behavior on color {
                CAnim {}
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Padding.veryhuge
                anchors.rightMargin: Padding.normal
                spacing: Padding.normal

                Symbol {
                    text: "search"
                    font.pixelSize: 19
                    color: inputArea.activeFocus ? root.colors.colPrimary : root.colors.colOnLayer2

                    Behavior on color {
                        CAnim {}
                    }
                }

                StyledTextField {
                    id: inputArea
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    placeholderText: root.placeholderText
                    placeholderTextColor: Qt.alpha(root.colors.colOnLayer2, 0.55)
                    color: root.colors.colOnLayer0
                    font: Fonts.request("main", Fonts.sizes.normal)
                    background: null
                    Keys.onEscapePressed: {
                        inputArea.text = "";
                        inputArea.focus = false;
                    }
                }

                Rectangle {
                    visible: inputArea.text.length > 0
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: Rounding.full
                    color: clearArea.containsMouse ? root.colors.colLayer3Hover : "transparent"

                    Behavior on color {
                        CAnim {}
                    }

                    Symbol {
                        anchors.centerIn: parent
                        text: "close"
                        font.pixelSize: 16
                        color: root.colors.colOnLayer2
                    }

                    MouseArea {
                        id: clearArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: inputArea.text = ""
                    }
                }
            }
        }

        RowLayout {
            spacing: Padding.small

            Repeater {
                model: root.actions.length

                delegate: Rectangle {
                    id: btn
                    required property int index
                    readonly property var item: root.actions[index]
                    readonly property bool toggled: Boolean(item?.toggled)

                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 46
                    implicitHeight: 46
                    radius: toggled ? Rounding.large : Rounding.full
                    color: toggled
                        ? root.colors.colPrimaryContainer
                        : btnArea.containsMouse ? root.colors.colLayer2Hover : root.colors.colLayer2
                    scale: btnArea.pressed ? 0.92 : 1

                    Behavior on radius {
                        SAnim {}
                    }

                    Behavior on color {
                        CAnim {}
                    }

                    Behavior on scale {
                        SAnim {}
                    }

                    Symbol {
                        anchors.centerIn: parent
                        text: btn.item?.icon ?? ""
                        font.pixelSize: 20
                        color: btn.toggled ? root.colors.colOnPrimaryContainer : root.colors.colOnLayer0

                        Behavior on color {
                            CAnim {}
                        }
                    }

                    MouseArea {
                        id: btnArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: btn.item?.action?.()
                    }
                }
            }
        }
    }

    Item {
        id: drawerWrap
        Layout.fillWidth: true
        Layout.preferredHeight: root.drawerOpen ? root.drawerHeight : 0
        clip: true
        visible: Layout.preferredHeight > 0.5

        Behavior on Layout.preferredHeight {
            SAnim {}
        }

        Item {
            id: drawerSlot
            anchors.left: parent.left
            anchors.right: parent.right
            height: root.drawerHeight
        }
    }
}

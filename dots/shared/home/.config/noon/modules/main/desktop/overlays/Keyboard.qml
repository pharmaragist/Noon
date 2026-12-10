import QtQuick
import QtQuick.Layouts
import qs.services

import qs.common
import qs.common.utils
import qs.common.widgets

Scope {
    id: root

    Variants {
        model: MonitorsInfo.focused

        StyledPanel {
            required property var modelData
            name: "keyboard_overlay"
            layerName: "popup_layer"
            screen: modelData
            visible: true
            _layer: "Overlay"

            anchors {
                bottom: true
            }
            mask: Region {
                item: bg
            }
            blur: BlurRegion {
                item: bg
            }
            margins {
                bottom: Sizes.elevationMargin
            }

            implicitHeight: bg.implicitHeight
            implicitWidth: bg.implicitWidth

            Timer {
                running: true
                interval: Mem.options.osd.timeout
                onTriggered: Globals.main.showKeyboardOL = false
            }

            StyledRect {
                id: bg
                implicitWidth: list?.contentWidth + Padding.massive
                implicitHeight: 100 + Padding.massive
                anchors.centerIn: parent
                radius: Rounding.huge
                color: Colors.colBackground
                clip: true
                enableAnimations: false

                ListView {
                    id: list
                    anchors.fill: parent
                    anchors.margins: Padding.large
                    orientation: ListView.Horizontal
                    clip: true
                    spacing: Padding.large
                    interactive: false
                    highlight: Item {
                        z: -1
                        x: list?.currentItem?.x
                        anchors.verticalCenter: parent.verticalCenter
                        width: list?.currentItem?.width
                        height: list?.currentItem?.height
                        Behavior on x {
                            Anim {}
                        }

                        StyledRect {
                            bouncy: true
                            anchors.centerIn: parent
                            radius: Rounding.large
                            implicitSize: list?.currentItem?.implicitSize
                            color: Colors.colPrimaryContainer

                            Anim on opacity {
                                from: 0
                                to: 1
                                duration: 500
                            }
                        }
                    }
                    currentIndex: model.findIndex(i => i === Compositor.currentKeyboardLayout)
                    model: Compositor?.keyboardLayouts ?? []
                    delegate: StyledRect {
                        id: dd
                        required property var modelData
                        required property int index
                        readonly property bool _selected: modelData === Compositor.currentKeyboardLayout
                        anchors.verticalCenter: parent?.verticalCenter
                        enableAnimations: false
                        implicitSize: 100
                        radius: Rounding.large
                        color: "transparent"
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Compositor.setKeyboardLayoutByIndex(dd.index)
                        }
                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Padding.small

                            StyledText {
                                leftPadding: Padding.small
                                text: modelData[0] + modelData[1]
                                font: Fonts.request("title", "huge")
                                color: _selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                            }
                            StyledText {
                                leftPadding: Padding.small
                                truncate: true
                                text: modelData
                                Layout.maximumWidth: dd.implicitWidth - Padding.huge
                                font: Fonts.request("main", "normal")
                                color: _selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                            }
                        }
                    }
                }
            }
        }
    }
}

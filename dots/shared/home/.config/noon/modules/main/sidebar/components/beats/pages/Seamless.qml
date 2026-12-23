import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.services

import "../"
import "../home"
import "../home/seamless"

BeatsPageContainer {
    id: root

    Item {
        id: content

        readonly property color baseColor: root.colors.colPrimaryContainer
        property color topColor: root.displayingLyrics ? Qt.darker(baseColor, 1.5) : baseColor
        property real gradientReach: root.displayingLyrics ? 0.0 : 0.35

        anchors.fill: parent
        clip: true

        Behavior on topColor {
            CAnim {}
        }

        Behavior on gradientReach {
            Anim {}
        }

        Rectangle {
            z: 0
            anchors.fill: parent
            visible: !!MediaPlayerService.player
            color: Colors.colLayer0

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: Colors.methods.transparentize(content.topColor, 0.55)
                    }
                    GradientStop {
                        position: content.gradientReach
                        color: Colors.methods.transparentize(content.baseColor, 0.65)
                    }
                    GradientStop {
                        position: 0.8
                        color: Colors.methods.transparentize(content.baseColor, 0.92)
                    }
                    GradientStop {
                        position: 1.0
                        color: "transparent"
                    }
                }
            }
        }

        StyledLoader {
            id: bigCover

            z: 1
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: parent.height * 0.72
            fade: true
            active: !root.displayingLyrics && !!MediaPlayerService.player

            sourceComponent: Item {
                anchors.fill: parent

                BlurredImage {
                    anchors.fill: parent
                    source: MediaPlayerService?.artUrl ?? ""
                    sourceSize: Qt.size(Math.max(1, width), Math.max(1, height))
                    tint: true
                    tintLevel: 0.21
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: fadeMask
                    }
                }

                Rectangle {
                    id: fadeMask

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Qt.rgba(1, 1, 1, 1)
                        }
                        GradientStop {
                            position: 0.5
                            color: Qt.rgba(1, 1, 1, 1)
                        }
                        GradientStop {
                            position: 0.95
                            color: Qt.rgba(1, 1, 1, 0)
                        }
                        GradientStop {
                            position: 1.0
                            color: Qt.rgba(1, 1, 1, 0)
                        }
                    }
                }
            }
        }

        LiveLyrics {
            id: activeLyrics

            z: 2
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: controlsCol.top
            anchors.margins: Padding.huge
            anchors.bottomMargin: Padding.normal
        }

        ColumnLayout {
            id: controlsCol

            z: 3
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Padding.massive
            spacing: Padding.large

            PlayerSelector {
                Layout.fillWidth: true
            }

            MediaPlayerControls {
                Layout.fillWidth: true
                hasLyrics: root.displayingLyrics
            }
        }
    }
}

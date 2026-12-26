import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.services
import "../"
import "../home"
import "../home/noon"

BeatsPageContainer {
    id: root

    RLayout {
        spacing: Padding.huge

        anchors.fill: parent
        anchors.margins: detached ? Padding.massive : Padding.large

        ColumnLayout {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Padding.large

            Item {
                id: topStage
                Layout.fillWidth: true
                Layout.fillHeight: true

                LiveLyrics {
                    id: activeLyrics
                }

                StyledRectangularShadow {
                    target: bigCover
                    show: !root.displayingLyrics
                }

                StyledLoader {
                    id: bigCover
                    readonly property real maxSize: Math.max(0, Math.min(parent.width, parent.height, 340) - Padding.large * 2)
                    anchors.centerIn: parent
                    width: maxSize
                    height: maxSize
                    scale: root.playing ? 1.0 : 0.90
                    fade: true
                    asynchronous: true
                    active: !root.displayingLyrics
                    visible: !root.displayingLyrics
                    sourceComponent: MusicCoverArt {
                        anchors.fill: parent
                        clip: true
                        radius: Rounding.silly
                        enableBorders: false
                    }
                    Behavior on scale {
                        Anim {}
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.margins: Padding.huge
                Layout.topMargin: 0
                spacing: Padding.small
                PlayerSelector {}
                MediaPlayerControls {
                    showCover: root.displayingLyrics
                }
            }
        }
    }
}

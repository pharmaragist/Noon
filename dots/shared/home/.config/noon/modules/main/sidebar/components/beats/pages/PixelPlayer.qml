import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.services
import "../"
import "../home"
import "../home/pixel"

BeatsPageContainer {
    id: root

    RLayout {
        spacing: Padding.huge

        anchors.fill: parent

        ColumnLayout {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: root.detached ? Padding.massive : Padding.large
            spacing: Padding.large

            Item {
                id: topStage
                Layout.fillWidth: true
                Layout.fillHeight: true

                LiveLyrics {
                    id: activeLyrics
                }

                StyledLoader {
                    id: bigCover
                    readonly property real maxSize: Math.max(0, Math.min(parent.width, parent.height) - Padding.large * 2)
                    anchors.centerIn: parent
                    width: maxSize
                    height: maxSize
                    scale: root.playing ? 1.0 : 0.92
                    fade: true
                    active: !root.displayingLyrics
                    visible: !root.displayingLyrics
                    sourceComponent: MusicCoverArt {
                        anchors.fill: parent
                        clip: true
                        radius: Rounding.large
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
                    hasLyrics: root.displayingLyrics
                }
            }
        }
    }
}

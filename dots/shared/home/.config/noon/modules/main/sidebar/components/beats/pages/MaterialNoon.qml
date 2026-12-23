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

        Item {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            LiveLyrics {
                id: activeLyrics
            }
            StyledRectangularShadow {
                target: bigCover
                show: BeatsService.lyricText === ""
            }
            StyledLoader {
                id: bigCover
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -35
                width: root.playing ? 320 : 285
                height: width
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
                Behavior on width {
                    Anim {}
                }
            }

            ColumnLayout {
                spacing: Padding.massive
                anchors.fill: parent
                anchors.margins: Padding.huge
                Spacer {}
                PlayerSelector {}
                MediaPlayerControls {
                    showCover: root.displayingLyrics
                }
            }
        }
    }
}

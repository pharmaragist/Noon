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

        Item {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: root.detached ? Padding.massive : Padding.large

            LiveLyrics {
                id: activeLyrics
            }

            StyledLoader {
                id: bigCover
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -135
                width: parent.width - Padding.massive - (root.playing ? Padding.normal : Padding.massive)
                height: width
                fade: true
                active: !root.displayingLyrics
                visible: !root.displayingLyrics
                sourceComponent: MusicCoverArt {
                    anchors.fill: parent
                    clip: true
                    radius: Rounding.large
                    enableBorders: false
                }
                Behavior on width {
                    Anim {}
                }
            }

            ColumnLayout {
                spacing: Padding.massive
                anchors.top: bigCover?.bottom ?? parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.left: parent.left
                anchors.margins: Padding.huge
                PlayerSelector {}
                MediaPlayerControls {
                    hasLyrics: root.displayingLyrics
                }
            }
        }
    }
}

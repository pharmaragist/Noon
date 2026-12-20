import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

StyledRect {
    id: root

    property var facade: null
    readonly property MprisPlayer player: facade?.player ?? MediaPlayerService.player
    readonly property var colors: facade?.colors ?? MediaPlayerService?.colors
    readonly property int playerCount: facade?.playerCount ?? (MediaPlayerService?.players?.length ?? 0)
    readonly property real progress: facade?.progress ?? (player?.length ? Math.max(0, Math.min(1, player.position / player.length)) : 0)
    readonly property string trackTitle: facade?.trackTitle ?? (TextUtils.cleanMusicTitle(player?.trackTitle) || "Unknown Track")
    readonly property string trackArtist: facade?.trackArtist ?? (TextUtils.cleanMusicTitle(player?.trackArtist) || "Unknown Artist")
    anchors.centerIn: parent
    width: 640
    height: 50
    topRadius: Rounding.verylarge
    clip: true
    color: "transparent"

    StyledImage {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 40
        source: root.player?.trackArtUrl ?? ""
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 50
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Colors.methods.transparentize(Colors.colLayer0, 0.65)
            }
            GradientStop {
                position: 0.65
                color: Colors.methods.transparentize(Colors.colLayer0, 0.15)
            }
            GradientStop {
                position: 1.0
                color: Colors.colLayer0
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Padding.huge
        anchors.rightMargin: Padding.huge
        spacing: Padding.large

        RippleButtonWithIcon {
            implicitSize: 40
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_previous"
            releaseAction: () => root.player?.previous()
        }

        StyledProgressBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            colors: root.colors
            sperm: root.player?.isPlaying ?? false
            value: root.progress
            valueBarGap: 6

            MouseArea {
                anchors.fill: parent
                onClicked: mouse => root.facade?.seekRatio(mouse.x / width)
                onPositionChanged: mouse => {
                    if (pressed)
                        root.facade?.seekRatio(mouse.x / width);
                }
            }
        }

        RippleButtonWithIcon {
            implicitSize: 40
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "forward_5"
            releaseAction: () => {
                if (root.player)
                    root.player.position += 5;
            }
        }

        RippleButtonWithIcon {
            implicitSize: 40
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_next"
            releaseAction: () => root.player?.next()
        }
    }
}

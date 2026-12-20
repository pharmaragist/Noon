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

    width: 460
    height: 150
    radius: Rounding.huge
    clip: true
    color: "transparent"

    StyledImage {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 120
        source: root.player?.trackArtUrl ?? ""
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 120
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: Colors.methods.transparentize(Colors.colLayer0, 0.75)
            }
            GradientStop {
                position: 0.65
                color: Colors.methods.transparentize(Colors.colLayer0, 0.25)
            }
            GradientStop {
                position: 1.0
                color: Colors.colLayer0
            }
        }
    }

    RowLayout {
        visible: bannerPlayers.count > 1
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Padding.large
        spacing: 4

        Repeater {
            id: bannerPlayers

            model: MediaPlayerService?.players

            delegate: StyledRect {
                required property var modelData
                required property int index
                readonly property bool active: index === (MediaPlayerService?.selectedPlayerIndex ?? 0)

                implicitSize: 28
                radius: Rounding.full
                color: active ? root.colors.colPrimary : Colors.methods.transparentize(Colors.colLayer0, 0.35)

                Symbol {
                    anchors.centerIn: parent
                    fill: 1
                    font.pixelSize: 14
                    text: MediaPlayerService.getIconForPlayer(modelData)
                    color: active ? root.colors.colOnPrimary : root.colors.colOnLayer0
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MediaPlayerService.selectedPlayerIndex = index
                }
            }
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Padding.huge
        spacing: Padding.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Padding.large

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Spacer {}
                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    Layout.maximumHeight: 30
                    Layout.maximumWidth: 300
                    font: Fonts.request("title", 24, {
                        weight: 700
                    })
                    color: root.colors.colPrimary
                    text: root.trackTitle
                }

                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    Layout.maximumHeight: 30
                    Layout.maximumWidth: 300
                    font: Fonts.request("title", 16, {
                        weight: 500
                    })
                    color: root.colors.colSubtext
                    text: root.trackArtist
                }
            }
            Spacer {}
            MaterialShapeWrappedSymbol {
                text: root.player?.playbackState === MprisPlaybackState.Playing ? "pause" : "play_arrow"
                iconSize: 24
                implicitSize: 52
                fill: 1
                _shape: root.player?.playbackState === MprisPlaybackState.Playing ? "Cookie12Sided" : "Cookie6Sided"
                colors: root.colors
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player?.togglePlaying()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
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
}

import qs.common
import qs.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Item {
    id: root

    readonly property MprisPlayer player: MediaPlayerService.player
    readonly property bool isPlaying: player?.playbackState === MprisPlaybackState.Playing
    readonly property var trackColors: MediaPlayerService?.colors

    Layout.fillWidth: true
    implicitHeight: contentCol.implicitHeight

    ColumnLayout {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Padding.veryhuge

        // Track title & artist
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                font: Fonts.request("title", 32)
                color: root.trackColors.colOnLayer0
                elide: Text.ElideRight
                text: root.player?.trackTitle || "No Title"
                horizontalAlignment: Text.AlignLeft
                truncate: true
            }

            StyledText {
                Layout.fillWidth: true
                font: Fonts.request("main", "large")
                color: root.trackColors.colSubtext
                elide: Text.ElideRight
                truncate: true
                text: root.player?.trackArtist || "No Artist"
                horizontalAlignment: Text.AlignLeft
            }
        }

        // Wavy StyledProgressBar + timestamps
        Item {
            Layout.fillWidth: true
            implicitHeight: 55

            StyledProgressBar {
                id: progressBar
                anchors.left: parent.left
                anchors.right: parent.right

                value: MediaPlayerService.currentTrackProgressRatio()
                highlightColor: root.trackColors.colPrimary
                trackColor: root.trackColors.colSurfaceContainerHigh
                highlightHeight: 30
                showDot: false
                valueBarHeight: 12
                valueBarGap: 10
                wavelength: 40

                MouseArea {
                    anchors.fill: parent
                    enabled: (root.player?.canSeek ?? false) && (root.player?.length ?? 0) > 0
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    property bool isDragging: false

                    onPressed: mouse => {
                        isDragging = true;
                        seekTo(mouse.x);
                    }

                    onPositionChanged: mouse => {
                        if (isDragging)
                            seekTo(mouse.x);
                    }

                    onReleased: isDragging = false

                    function seekTo(x) {
                        if (!root.player?.canSeek || !root.player?.length)
                            return;
                        const ratio = Math.max(0, Math.min(1, x / width));
                        root.player.position = ratio * root.player.length;
                    }
                }
            }

            RowLayout {
                anchors.left: progressBar.left
                anchors.right: progressBar.right
                anchors.top: progressBar.bottom
                anchors.topMargin: Padding.large

                StyledText {
                    text: this.methods.friendlyTimeForSeconds(root.player?.position)
                    color: root.trackColors.colSecondary
                    font: Fonts.request("main", 15)
                }

                Spacer {}

                StyledText {
                    text: this.methods.friendlyTimeForSeconds(root.player?.length)
                    color: root.trackColors.colSecondary
                    font: Fonts.request("main", 15)
                }
            }
        }

        // Transport + Repeat/Shuffle row
        RowLayout {
            Layout.fillWidth: true
            spacing: Padding.normal

            ControlButton {
                materialIcon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                enabled: root.player && root.player.canControl
                toggled: root.player?.loopState !== MprisLoopState.None
                releaseAction: () => MediaPlayerService.cycleRepeat()
            }

            Spacer {}

            ButtonGroup {
                spacing: Padding.normal

                MediaButton {
                    materialIcon: "skip_previous"
                    enabled: root.player?.canGoPrevious
                    releaseAction: () => root.player?.previous()
                }

                MediaButton {
                    id: playButton
                    toggled: !!root.player
                    enabled: !!root.player
                    onClicked: root.player.togglePlaying()
                    buttonRadius: Rounding.huge
                    clickedWidth: 160
                    buttonRadiusPressed: Rounding.silly
                    materialIcon: root.isPlaying ? "pause" : "play_arrow"
                    materialIconFill: 1
                }

                MediaButton {
                    materialIcon: "skip_next"
                    enabled: root.player?.canGoNext
                    releaseAction: () => root.player?.next()
                }
            }

            Spacer {}

            ControlButton {
                materialIcon: "shuffle"
                enabled: root.player?.canControl
                toggled: root.player?.shuffle ?? false
                releaseAction: () => {
                    if (root.player)
                        root.player.shuffle = !root.player.shuffle;
                }
            }
        }
    }

    component ControlButton: GroupButtonWithIcon {
        id: ctrlBtn
        baseSize: 50
        baseWidth: 56
        layerNumber: 4
        colors: root.trackColors
        buttonRadius: Rounding.huge
        buttonRadiusPressed: Rounding.veryhuge
        Layout.fillHeight: false
        Layout.fillWidth: false

        symbol {
            fill: ctrlBtn.toggled ? 1 : 0
            iconSize: 20
        }
    }

    component MediaButton: GroupButtonWithIcon {
        baseSize: 74
        baseWidth: 90
        layerNumber: 3
        colors: root.trackColors
        buttonRadius: Rounding.silly
        buttonRadiusPressed: Rounding.large
        iconSize: 28
        materialIconFill: 0
    }
}

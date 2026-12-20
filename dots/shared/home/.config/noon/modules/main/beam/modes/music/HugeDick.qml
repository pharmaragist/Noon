import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

RowLayout {
    id: root

    property var facade: null
    readonly property MprisPlayer player: facade?.player ?? MediaPlayerService.player
    readonly property var colors: facade?.colors ?? MediaPlayerService?.colors
    readonly property int playerCount: facade?.playerCount ?? (MediaPlayerService?.players?.length ?? 0)
    readonly property real progress: facade?.progress ?? (player?.length ? Math.max(0, Math.min(1, player.position / player.length)) : 0)
    readonly property string trackTitle: facade?.trackTitle ?? (TextUtils.cleanMusicTitle(player?.trackTitle) || "Unknown Track")
    readonly property string trackArtist: facade?.trackArtist ?? (TextUtils.cleanMusicTitle(player?.trackArtist) || "Unknown Artist")

    width: 500
    height: 120
    spacing: Padding.large

    StyledRect {
        Layout.fillHeight: true
        Layout.margins: Padding.large
        Layout.rightMargin: 0
        implicitWidth: 108
        radius: Rounding.verylarge
        color: root.colors.colLayer1

        GridLayout {
            anchors.fill: parent
            anchors.margins: 6
            columns: 2
            rowSpacing: Padding.small
            columnSpacing: Padding.small

            GroupButtonWithIcon {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                toggled: true
                colors: root.colors
                buttonRadius: Rounding.large
                buttonRadiusPressed: Rounding.small
                materialIcon: root.player?.playbackState === MprisPlaybackState.Playing ? "pause" : "play_arrow"
                materialIconFill: 1
                onClicked: root.player?.togglePlaying()
            }

            RippleButtonWithIcon {
                Layout.fillWidth: true
                implicitHeight: 34
                colors: root.colors
                buttonRadius: Rounding.large
                colBackground: root.colors.colLayer2
                materialIcon: "skip_previous"
                releaseAction: () => root.player?.previous()
            }

            RippleButtonWithIcon {
                Layout.fillWidth: true
                implicitHeight: 34
                colors: root.colors
                buttonRadius: Rounding.large
                colBackground: root.colors.colLayer2
                materialIcon: "skip_next"
                releaseAction: () => root.player?.next()
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: Padding.large
        Layout.bottomMargin: Padding.large
        Layout.rightMargin: deckRail.count > 1 ? 0 : Padding.huge
        spacing: Padding.tiny

        RowLayout {
            Layout.fillWidth: true
            spacing: Padding.large

            CroppedImage {
                Layout.preferredWidth: 60
                Layout.preferredHeight: 60
                source: root.player?.trackArtUrl ?? ""
                antialiasing: true
                mipmap: true
                cache: false
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                radius: Rounding.large
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    font: Fonts.request("title", 20, {
                        weight: 600
                    })
                    color: root.colors.colOnLayer0
                    text: root.trackTitle
                }

                StyledText {
                    Layout.fillWidth: true
                    truncate: true
                    font: Fonts.request("main", 16)
                    color: root.colors.colSubtext
                    text: root.trackArtist
                }
            }
        }

        Spacer {}

        RowLayout {
            Layout.fillWidth: true
            spacing: Padding.small

            StyledProgressBar {
                Layout.fillWidth: true
                Layout.preferredHeight: 14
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
                implicitSize: 28
                colors: root.colors
                buttonRadius: Rounding.full
                colBackground: "transparent"
                materialIcon: "forward_5"
                releaseAction: () => {
                    if (root.player)
                        root.player.position += 5;
                }
            }
        }
    }

    StyledRect {
        visible: deckRail.count > 1
        Layout.fillHeight: true
        Layout.topMargin: Padding.large
        Layout.bottomMargin: Padding.large
        Layout.rightMargin: Padding.large
        implicitWidth: 30
        radius: Rounding.full
        color: root.colors.colLayer1

        CLayout {
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                id: deckRail

                model: MediaPlayerService?.players

                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool active: index === (MediaPlayerService?.selectedPlayerIndex ?? 0)

                    width: 22
                    height: active ? 28 : 22

                    Rectangle {
                        anchors.fill: parent
                        radius: Rounding.full
                        color: active ? root.colors.colPrimary : "transparent"
                    }

                    Symbol {
                        anchors.centerIn: parent
                        fill: 1
                        font.pixelSize: 13
                        text: MediaPlayerService.getIconForPlayer(modelData)
                        color: active ? root.colors.colOnPrimary : root.colors.colSubtext
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaPlayerService.selectedPlayerIndex = index
                    }

                    Behavior on height {
                        Anim {}
                    }
                }
            }
        }
    }
}

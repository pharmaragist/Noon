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

    width: 440
    height: 140
    spacing: Padding.normal

    CroppedImage {
        Layout.leftMargin: Padding.huge
        Layout.preferredHeight: 110
        Layout.preferredWidth: 110
        source: root.player?.trackArtUrl ?? ""
        antialiasing: true
        mipmap: true
        cache: false
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        radius: Rounding.huge
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.margins: Padding.huge
        spacing: Padding.small

        RowLayout {
            visible: railPlayers.count > 1
            spacing: 4

            Repeater {
                id: railPlayers

                model: MediaPlayerService?.players

                delegate: StyledRect {
                    required property var modelData
                    required property int index
                    readonly property bool active: index === (MediaPlayerService?.selectedPlayerIndex ?? 0)

                    implicitWidth: active ? 26 : 8
                    implicitHeight: 8
                    radius: Rounding.full
                    color: active ? root.colors.colPrimary : root.colors.colLayer2

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaPlayerService.selectedPlayerIndex = index

                        StyledToolTip {
                            extraVisibleCondition: parent.containsMouse
                            content: modelData.identity ?? modelData.desktopEntry ?? modelData.dbusName
                        }
                    }

                    Behavior on implicitWidth {
                        Anim {}
                    }
                }
            }
        }

        Spacer {}

        StyledText {
            Layout.fillWidth: true
            truncate: true
            font: Fonts.request("title", 20)
            color: root.colors.colOnLayer0
            text: root.trackTitle
        }

        StyledText {
            Layout.fillWidth: true
            truncate: true
            font: Fonts.request("reading", 13)
            color: root.colors.colPrimary
            text: root.trackArtist
        }

        Spacer {}

        StyledProgressBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            colors: root.colors
            sperm: root.player?.isPlaying ?? false
            value: root.progress
            valueBarGap: 5

            MouseArea {
                anchors.fill: parent
                onClicked: mouse => root.facade?.seekRatio(mouse.x / width)
                onPositionChanged: mouse => {
                    if (pressed)
                        root.facade?.seekRatio(mouse.x / width);
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillHeight: true
        Layout.margins: Padding.large
        Layout.leftMargin: 0
        spacing: 4

        RippleButtonWithIcon {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 32
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_next"
            releaseAction: () => root.player?.next()
        }

        GroupButtonWithIcon {
            Layout.alignment: Qt.AlignHCenter
            baseSize: 44
            toggled: true
            colors: root.colors
            buttonRadius: root.player?.isPlaying ? Rounding.normal : Rounding.full
            buttonRadiusPressed: Rounding.large
            materialIcon: root.player?.playbackState === MprisPlaybackState.Playing ? "pause" : "play_arrow"
            materialIconFill: 1
            onClicked: root.player?.togglePlaying()
        }

        RippleButtonWithIcon {
            Layout.alignment: Qt.AlignHCenter
            implicitSize: 32
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_previous"
            releaseAction: () => root.player?.previous()
        }
    }
}

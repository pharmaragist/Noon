import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

ColumnLayout {
    id: root

    property var facade: null
    readonly property MprisPlayer player: facade?.player ?? MediaPlayerService.player
    readonly property var colors: facade?.colors ?? MediaPlayerService?.colors
    readonly property int playerCount: facade?.playerCount ?? (MediaPlayerService?.players?.length ?? 0)
    readonly property real progress: facade?.progress ?? (player?.length ? Math.max(0, Math.min(1, player.position / player.length)) : 0)
    readonly property string trackTitle: facade?.trackTitle ?? (TextUtils.cleanMusicTitle(player?.trackTitle) || "Unknown Track")
    readonly property string trackArtist: facade?.trackArtist ?? (TextUtils.cleanMusicTitle(player?.trackArtist) || "Unknown Artist")

    width: 260
    height: 280
    spacing: Padding.small

    CroppedImage {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.margins: Padding.large
        Layout.bottomMargin: 0
        source: root.player?.trackArtUrl ?? ""
        antialiasing: true
        mipmap: true
        cache: false
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        radius: Rounding.verylarge
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Padding.huge
        Layout.rightMargin: Padding.huge
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            truncate: true
            font: Fonts.request("title", 18)
            color: root.colors.colOnLayer0
            text: root.trackTitle
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            truncate: true
            font: Fonts.request("reading", 13)
            color: root.colors.colPrimary
            text: root.trackArtist
        }
    }

    StyledProgressBar {
        Layout.fillWidth: true
        Layout.leftMargin: Padding.huge
        Layout.rightMargin: Padding.huge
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

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: stackedPlayers.count > 1 ? 0 : Padding.large
        spacing: Padding.large

        RippleButtonWithIcon {
            implicitSize: 34
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_previous"
            releaseAction: () => root.player?.previous()
        }

        GroupButtonWithIcon {
            baseSize: 44
            toggled: true
            colors: root.colors
            buttonRadius: Rounding.full
            buttonRadiusPressed: Rounding.normal
            materialIcon: root.player?.playbackState === MprisPlaybackState.Playing ? "pause" : "play_arrow"
            materialIconFill: 1
            onClicked: root.player?.togglePlaying()
        }

        RippleButtonWithIcon {
            implicitSize: 34
            colors: root.colors
            buttonRadius: Rounding.full
            colBackground: "transparent"
            materialIcon: "skip_next"
            releaseAction: () => root.player?.next()
        }
    }

    StyledRect {
        visible: stackedPlayers.count > 1
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: Padding.large
        implicitWidth: stackedRow.implicitWidth + Padding.small * 2
        implicitHeight: 26
        radius: Rounding.full
        color: root.colors.colLayer1

        RowLayout {
            id: stackedRow

            anchors.centerIn: parent
            spacing: 2

            Repeater {
                id: stackedPlayers

                model: MediaPlayerService?.players

                delegate: StyledRect {
                    required property var modelData
                    required property int index
                    readonly property bool active: index === (MediaPlayerService?.selectedPlayerIndex ?? 0)

                    implicitSize: 20
                    radius: Rounding.full
                    color: active ? root.colors.colPrimary : "transparent"

                    Symbol {
                        anchors.centerIn: parent
                        fill: 1
                        font.pixelSize: 12
                        text: MediaPlayerService.getIconForPlayer(modelData)
                        color: active ? root.colors.colOnPrimary : root.colors.colSubtext
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaPlayerService.selectedPlayerIndex = index
                    }
                }
            }
        }
    }
}

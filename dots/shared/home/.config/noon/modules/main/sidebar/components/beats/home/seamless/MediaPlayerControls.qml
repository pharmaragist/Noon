import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.services

Item {
    id: root

    property bool hasLyrics: false
    readonly property MprisPlayer player: MediaPlayerService.player
    readonly property bool isPlaying: player?.playbackState === MprisPlaybackState.Playing
    readonly property var trackColors: MediaPlayerService?.colors ?? Colors

    Layout.fillWidth: true
    implicitHeight: 360

    ColumnLayout {
        id: mainCol

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        spacing: 25

        RowLayout {
            Layout.fillWidth: true
            Layout.maximumHeight: 75
            spacing: Padding.massive

            Revealer {
                reveal: root.hasLyrics
                implicitWidth: reveal ? 75 : 0
                implicitHeight: 75

                CroppedImage {
                    anchors.centerIn: parent
                    visible: root.hasLyrics
                    radius: Rounding.large
                    source: MediaPlayerService.artUrl
                    implicitSize: 75
                    tint: true
                    tintLevel: 0.8
                    tintColor: root.trackColors.colSecondaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true

                StyledText {
                    Layout.maximumHeight: 50
                    Layout.fillWidth: true
                    font: Fonts.request("title", 32)
                    color: root.trackColors.colOnLayer0
                    text: root.player?.trackTitle || "No Title"
                    truncate: true
                }

                StyledText {
                    Layout.maximumHeight: 20
                    Layout.fillWidth: true
                    font: Fonts.request("main", "large")
                    color: root.trackColors.colSubtext
                    truncate: true
                    text: root.player?.trackArtist || "No Artist"
                }
            }
        }

        StyledProgressBar {
            id: progressBar

            Layout.fillWidth: true
            sperm: false
            value: root.player ? Math.max(0, Math.min(1, (root.player.position ?? 0) / Math.max(1, root.player.length ?? 1))) : 0
            colors: root.trackColors
            showDot: false
            valueBarHeight: 12
            valueBarGap: 10
            wavelength: 40

            MouseArea {
                property bool isDragging: false

                anchors.fill: parent
                enabled: !!root.player?.canSeek && (root.player?.length ?? 0) > 0
                hoverEnabled: true

                function seekTo(x) {
                    if (!root.player?.canSeek || !root.player?.length)
                        return;
                    const ratio = Math.max(0, Math.min(1, x / width));
                    root.player.position = ratio * root.player.length;
                }

                onPressed: mouse => {
                    isDragging = true;
                    seekTo(mouse.x);
                }
                onPositionChanged: mouse => {
                    if (isDragging)
                        seekTo(mouse.x);
                }
                onReleased: isDragging = false
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Padding.silly

            IconButton {
                size: 45
                iconSize: 45
                icon: "skip_previous"
                enabled: !!root.player?.canGoPrevious
                onClicked: root.player?.previous()
            }

            IconButton {
                size: 74
                iconSize: 72
                icon: root.isPlaying ? "pause" : "play_arrow"
                enabled: !!root.player
                onClicked: root.player?.togglePlaying()
            }

            IconButton {
                size: 45
                iconSize: 45
                icon: "skip_next"
                enabled: !!root.player?.canGoNext
                onClicked: root.player?.next()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Padding.large
            Layout.rightMargin: Padding.large

            IconButton {
                icon: "shuffle"
                enabled: !!root.player?.canControl
                toggled: root.player?.shuffle ?? false
                onClicked: root.player && (root.player.shuffle = !root.player.shuffle)
                fill: 0
                iconSize: 24
            }

            Spacer {}

            IconButton {
                icon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                enabled: !!root.player?.canControl
                toggled: root.player?.loopState !== MprisLoopState.None
                onClicked: MediaPlayerService.cycleRepeat()
                fill: 0
                iconSize: 24
            }

            Spacer {}

            IconButton {
                icon: "lyrics"
                toggled: root.hasLyrics
                onClicked: Mem.beats.options.showLyrics = !Mem.beats.options.showLyrics
                fill: 0
                iconSize: 24
            }

            Spacer {}

            IconButton {
                readonly property string currentTrackPath: Mem.beats.directory + "/" + (BeatsService.currentTrackIndexedInfo?.file ?? "")

                icon: "delete"
                enabled: Paths.methods.exists(currentTrackPath)
                onClicked: deleteConfirmDialog.request(currentTrackPath)
                fill: 0
                iconSize: 24
            }
        }
    }

    BottomDialog {
        id: deleteConfirmDialog

        property string currentFile: ""

        function request(path) {
            if (!path)
                return;
            show = true;
            currentFile = path;
        }

        z: 100
        colors: root.trackColors
        hint: false
        scrim: false
        baseHeight: 100
        revealOnWheel: false
        enableStagedReveal: false
        bottomAreaReveal: false

        contentItem: RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Padding.veryhuge
            anchors.rightMargin: Padding.veryhuge

            StyledText {
                font: Fonts.request("banner", "normal")
                text: "Are you sure ?"
                color: root.trackColors.colOnSurface
                Layout.fillWidth: true
            }

            IconButton {
                Layout.fillWidth: false
                Layout.preferredHeight: 45
                icon: "close"
                onClicked: deleteConfirmDialog.show = false
            }

            IconButton {
                Layout.fillWidth: false
                Layout.preferredHeight: 45
                icon: "delete"
                onClicked: {
                    NoonUtils.trash(deleteConfirmDialog.currentFile);
                    deleteConfirmDialog.show = false;
                }
            }
        }
    }

    component IconButton: Item {
        id: btn

        property string icon: ""
        property int size: iconSize * 2
        property int iconSize: 26
        property bool toggled: false
        property real fill: 1

        signal clicked

        implicitWidth: size
        implicitHeight: size
        opacity: enabled ? 1 : 0.4
        scale: area.pressed ? 0.85 : 1

        Behavior on scale {
            Anim {}
        }

        Symbol {
            anchors.centerIn: parent
            icon: btn.icon
            iconSize: btn.iconSize
            color: btn.toggled ? root.trackColors.colPrimary : root.trackColors.colOnLayer0
            fill: btn.toggled ? 1 : btn.fill
            animateChange: true
            animationDuration: Animations.durations.normal
        }

        Rectangle {
            width: 4
            height: 4
            radius: 2
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            color: root.trackColors.colPrimary
            opacity: btn.toggled ? 1 : 0
            scale: btn.toggled ? 1 : 0.4

            Behavior on opacity {
                Anim {}
            }
            Behavior on scale {
                Anim {}
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            onClicked: btn.clicked()
        }
    }
}

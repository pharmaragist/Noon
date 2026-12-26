import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    readonly property bool playing: MediaPlayerService.player?.playbackState === MprisPlaybackState.Playing
    readonly property bool displayingLyrics: activeLyrics.showContent && Mem.options.beats.showLyrics
    readonly property var colors: MediaPlayerService?.colors ?? Colors

    Keys.onPressed: event => {
        const ctrl = event.modifiers & Qt.ControlModifier;
        const shift = event.modifiers & Qt.ShiftModifier;
        const player = MediaPlayerService.player;
        const audio = AudioService?.sink?.audio;

        if (ctrl && shift) {
            switch (event.key) {
            case Qt.Key_R:
                BeatsService.fetchLyrics(MediaPlayerService.artist || "", MediaPlayerService.title || "");
                break;
            case Qt.Key_Right:
                player?.canControl && player.next();
                break;
            case Qt.Key_Left:
                player?.canControl && player.previous();
                break;
            case Qt.Key_S:
                player && (player.shuffle = !player.shuffle);
                break;
            default:
                return;
            }
        } else if (ctrl && event.key === Qt.Key_R) {
            MediaPlayerService.cycleRepeat();
        } else {
            switch (event.key) {
            case Qt.Key_Up:
                audio && (audio.volume = Math.min(1.0, audio.volume + 0.05));
                break;
            case Qt.Key_Down:
                audio && (audio.volume = Math.max(0.0, audio.volume - 0.05));
                break;
            case Qt.Key_Space:
                player?.togglePlaying();
                break;
            case Qt.Key_Right:
                player?.canSeek && player.length && (player.position = Math.min(player.length, player.position + 10));
                break;
            case Qt.Key_Left:
                player?.canSeek && player.length && (player.position = Math.max(0, player.position - 10));
                break;
            default:
                return;
            }
        }
        event.accepted = true;
    }
}

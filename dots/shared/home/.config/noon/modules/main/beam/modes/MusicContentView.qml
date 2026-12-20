import QtQuick
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services
import "music"

ContentViewItem {
    id: root

    readonly property string style: Mem.options.beam.music?.style ?? "Ribbon"
    readonly property var player: MediaPlayerService.player
    readonly property var colors: MediaPlayerService?.colors
    readonly property int playerCount: MediaPlayerService?.players?.length ?? 0
    readonly property real progress: player?.length ? Math.max(0, Math.min(1, player.position / player.length)) : 0
    readonly property string trackTitle: TextUtils.cleanMusicTitle(player?.trackTitle) || "Unknown Track"
    readonly property string trackArtist: TextUtils.cleanMusicTitle(player?.trackArtist) || "Unknown Artist"

    function cyclePlayer() {
        if (playerCount > 1)
            MediaPlayerService.selectedPlayerIndex = (MediaPlayerService.selectedPlayerIndex + 1) % playerCount;
    }

    function seekRatio(ratio) {
        if (!player?.canSeek || !player?.length)
            return;
        player.position = Math.max(0, Math.min(1, ratio)) * player.length;
    }

    contentItem: StyledLoader {
        id: loader

        source: Qt.resolvedUrl("music/" + root.style + ".qml")
        onLoaded: {
            if (!item)
                return;
            if ("facade" in item)
                item.facade = Qt.binding(() => root);
            loader.width = item.width;
            loader.height = item.height;
        }
    }
}

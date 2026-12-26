pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

import qs.data
import qs.common
import qs.common.utils
import qs.common.widgets
import qs.common.functions

Singleton {
    id: root

    property int selectedPlayerIndex: 0
    property real position: 0
    property double _lastTick: 0
    readonly property var player: players[selectedPlayerIndex] ?? null
    readonly property bool _playing: isPlaying(player)
    readonly property var colors: palette.colors
    readonly property real duration: {
        const len = player?.length ?? 0;
        return Number.isFinite(len) && len > 0 ? len : 0;
    }
    readonly property real progress: duration > 0 ? Math.max(0, Math.min(1, position / duration)) : 0

    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property string title: player ? TextUtils.cleanMusicTitle(player.trackTitle) : "No Title"
    readonly property string artist: player ? TextUtils.cleanMusicTitle(player.trackArtist) : "No Artist"

    readonly property var players: Mpris?.players?.values.filter(p => {
        const hasDbus = !!p?.dbusName;
        const title = p?.trackTitle?.toLowerCase() ?? "";
        const notExcluded = !Mem.options.beats.excludedPlayers.includes(p.dbusName ?? p);
        const hasValidTitle = title.length > 0 && !(/undefined|unknown/.test(title));

        return hasDbus && notExcluded && hasValidTitle;
    })

    readonly property QtObject symbolData: SymbolData {}

    onPlayersChanged: root.selectedPlayerIndex = root.playerIndex()
    onPlayerChanged: syncPosition()
    onTitleChanged: syncPosition()
    on_PlayingChanged: {
        syncPosition();
        _lastTick = Date.now();
    }

    function syncPosition() {
        const pos = player?.position ?? 0;
        position = Number.isFinite(pos) && pos >= 0 ? pos : 0;
        _lastTick = Date.now();
    }

    function playerIndex() {
        if (!players || players.length === 0)
            return 0;
        const baets = players.findIndex(p => /noon/.test(p?.dbusName.toLowerCase()));
        if (baets >= 0)
            return baets;
        const playingIndex = players.findIndex(p => p.isPlaying);
        return playingIndex >= 0 ? playingIndex : 0;
    }

    function isPlaying(p) {
        return !!p && p.playbackState === MprisPlaybackState.Playing;
    }

    function stopPlayer() {
        root.player?.stop();
    }

    function currentTrackProgressRatio(p = root.player) {
        if (p === root.player)
            return root.progress;
        const pos = p?.position ?? 0;
        const len = p?.length ?? 0;
        if (!Number.isFinite(pos) || !Number.isFinite(len) || len <= 0)
            return 0;
        return Math.max(0, Math.min(1, pos / len));
    }

    function cycleRepeat(p = root.player) {
        if (!p?.canControl)
            return;
        p.loopState = ({
                [MprisLoopState.None]: MprisLoopState.Playlist,
                [MprisLoopState.Playlist]: MprisLoopState.Track,
                [MprisLoopState.Track]: MprisLoopState.None
            })[p.loopState] ?? MprisLoopState.None;
    }

    function getIconForPlayer(p, fallback = "music_note") {
        if (!p)
            return fallback;

        const dic = symbolData?.mediaMap ?? ({});
        const criteria = ["identity", "desktopEntry", "dbusName"];
        const matches = (str, target) => (str ?? "").toLowerCase().includes(target);

        for (const [key, result] of Object.entries(dic)) {
            if (criteria.some(rule => matches(p[rule], key)))
                return result ?? fallback;
        }
        return fallback;
    }

    Connections {
        target: root.player
        function onPositionChanged() {
            root.syncPosition();
        }
    }

    Timer {
        id: positionTimer
        interval: 1000
        repeat: true
        running: root._playing && root.duration > 0
        onTriggered: {
            const now = Date.now();
            const dt = (now - root._lastTick) / 1000;
            root._lastTick = now;
            if (dt > 0)
                root.position = Math.min(root.duration, root.position + dt);
        }
    }

    MaterialColorsGenerator {
        id: palette
        active: root.artUrl.length > 0 && Mem.options.beats.adaptiveTheme
        source: root.artUrl
        scheme: "scheme-fidelity"
    }
}

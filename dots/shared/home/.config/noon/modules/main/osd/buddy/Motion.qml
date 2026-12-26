import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.common
import qs.services
import "lines.js" as Lines

Item {
    id: root

    property var panel: null
    property bool hovered: false
    property real hoverX: 0.5
    property real hoverY: 0.5
    property string emote: ""
    property string bubbleText: ""
    property int bubbleTick: 0

    property bool petting: false
    property real _impV: 0
    property real _impA: 0
    property real _phase: 0
    property real _lookX: 0
    property real _lookY: 0
    property int _drags: 0
    property int _pokes: 0
    property int _doneCount: 0
    property int _notifCount: 0
    property bool _netUp: true
    property string _appCat: ""
    property var _lastLine: ({})
    property real _lastSayAt: -1e9
    property int _petDir: 0
    property int _petStrokes: 0
    property real _petLastX: 0
    property real _petLastFlip: 0

    readonly property var _ranks: ({
            happy: 1,
            curious: 1,
            sad: 1,
            vibing: 1,
            sleepy: 1,
            sleep: 1,
            think: 2,
            angry: 3,
            crying: 3,
            listen: 3,
            alert: 4
        })
    readonly property var _idleEmotes: ["wink", "peek", "hum", "yawn"]
    readonly property int _bubbleCooldownMs: 8000

    readonly property bool idle: Compositor.idleMonitor.isIdle
    readonly property bool quiet: Boolean(Globals.topLevel?.fullscreen) || Boolean(RecordingService.isRecording)
    readonly property var persona: Mem.store.buddy.personalities?.[Mem.options.buddy.personality] ?? Mem.store.buddy.personalities?.roasty ?? ({})
    readonly property real valence: snap((persona.bias?.v ?? 0) + _impV + Math.sin(_phase * 0.65) * 0.1)
    readonly property real arousal: snap((persona.bias?.a ?? 0) + _impA + Math.cos(_phase * 0.48) * 0.09 - (idle ? 0.35 : 0))
    readonly property real gazeX: hovered ? (hoverX - 0.5) * 1.6 : idle ? 0 : _lookX
    readonly property real gazeY: hovered ? (hoverY - 0.5) * 1.4 : idle ? 0.18 : _lookY
    readonly property bool bobbing: (Boolean(MediaPlayerService._playing) || Boolean(VoiceService.speaking)) && !idle
    readonly property bool glowActive: Boolean(VoiceService.recording)

    function snap(x) {
        return Math.round(Math.max(-1, Math.min(1, x)) * 20) / 20;
    }

    function impulse(v, a) {
        _impV = Math.max(-1, Math.min(1, _impV + v));
        _impA = Math.max(-1, Math.min(1, _impA + a));
    }

    function rank(name) {
        return _ranks[name.split(":")[0]] ?? 0;
    }

    function canFlash(name) {
        return rank(name) >= rank(emote);
    }

    function say(key, urgent) {
        if (quiet)
            return;
        const pool = persona.phrases?.[key] ?? Mem.store.buddy.personalities?.roasty?.phrases?.[key];
        if (!pool?.length)
            return;
        const now = Date.now();
        if (!urgent && now - _lastSayAt < _bubbleCooldownMs)
            return;
        _lastSayAt = now;
        bubbleText = _lastLine[key] = Lines.pickFrom(pool, _lastLine[key]);
        bubbleTick++;
        if (VoiceService.bubblesEnabled && bubbleText)
            VoiceService.speak(bubbleText);
    }

    function flash(name, ms, key) {
        if (!canFlash(name))
            return false;
        emote = name;
        emoteTimer.interval = ms;
        emoteTimer.restart();
        if (key)
            say(key, rank(name) >= 3 || key === "boot" || key === "wake");
        return true;
    }

    function react(name, ms, key, v, a) {
        if (!canFlash(name))
            return false;
        impulse(v, a);
        return flash(escalate(name), ms, key);
    }

    function escalate(name) {
        const [family, level] = name.split(":"), [old, was] = emote.split(":");
        if (!level || family !== old)
            return name;
        return family + ":" + Math.min(1, Math.max(Number(level), Number(was ?? 1) + 0.2)).toFixed(1);
    }

    function pose(name) {
        if (rank(name) >= rank(emote))
            emote = name;
    }

    function rest() {
        emote = panel?.dragging ? "angry:0.7" : idle ? "sleep" : VoiceService.recording ? "listen" : Harness.isResponding || Harness.liveThinking || VoiceService.transcribing ? "think" : "";
    }

    function cool() {
        const [name, level] = emote.split(":");
        if (!(level > 0.25) || panel?.dragging)
            return rest();
        emote = name + ":" + (level - 0.2).toFixed(1);
        emoteTimer.interval = 900;
        emoteTimer.restart();
    }

    function settle(from) {
        if (emote === from)
            rest();
    }

    function setPersonality(id) {
        if (!Mem.store.buddy.personalities?.[id])
            return;
        Mem.options.buddy.personality = id;
        _lastLine = ({});
        say("wake", true);
    }

    function setStyle(id) {
        Mem.options.buddy.style = id;
    }

    function pet() {
        if (panel?.dragging || emote === "listen" || rank(emote) >= 4)
            return;
        _impV = Math.min(1, _impV + 0.3);
        _impA = Math.max(-1, _impA - 0.3);
        _pokes = 0;
        _drags = 0;
        petting = true;
        petTimer.restart();
        emote = escalate("happy:0.6");
        emoteTimer.interval = 3000;
        emoteTimer.restart();
        say("pet");
    }

    function trackPet() {
        if (!hovered)
            return;
        const dx = hoverX - _petLastX;
        if (Math.abs(dx) < 0.015)
            return;
        const now = Date.now(), dir = dx > 0 ? 1 : -1;
        _petLastX = hoverX;
        if (_petDir === 0) {
            _petDir = dir;
            _petLastFlip = now;
            return;
        }
        if (dir === _petDir)
            return;
        const dt = now - _petLastFlip;
        _petDir = dir;
        _petLastFlip = now;
        _petStrokes = dt >= 120 && dt <= 1400 ? _petStrokes + 1 : 1;
        petting = true;
        petTimer.restart();
        if (_petStrokes < 3)
            return;
        _petStrokes = 0;
        pet();
    }

    onHoveredChanged: {
        _petDir = 0;
        _petStrokes = 0;
        petting = false;
        petTimer.stop();
        if (hovered) {
            _petLastX = hoverX;
            _petLastFlip = Date.now();
        }
    }

    onHoverXChanged: trackPet()

    function poke() {
        pokeReset.restart();
        if (++_pokes >= 2)
            react("angry:0.4", 6000, "pokeAnnoyed", -0.65, 0.55);
        else
            react("curious", 2000, "poke", 0.18, 0.35);
    }

    property var _hooks: []

    function hooks() {
        return [[ToplevelManager.activeToplevelChanged, () => {
                    const win = ToplevelManager.activeToplevel;
                    const cat = Lines.categoryForApp(win?.appId, win?.title);
                    if (cat && cat !== _appCat)
                        flash("curious", 2500, _appCat = cat);
                }], [MediaPlayerService._playingChanged, () => {
                    if (MediaPlayerService._playing)
                        return react("vibing", 3600, "musicStart", 0.35, 0.3);
                    impulse(-0.12, -0.1);
                    flash("sad:0.4", 2000, "musicStop");
                }], [Notifications.popupListChanged, () => {
                    const list = Notifications.popupList, added = (list?.length ?? 0) > _notifCount;
                    _notifCount = list?.length ?? 0;
                    if (!added || Notifications.silent)
                        return;
                    if (list[0]?.urgency === NotificationUrgency.Critical)
                        react("alert", 3400, "notifCrit", -0.25, 0.65);
                    else
                        react("curious:0.6", 2400, "notif", 0.1, 0.25);
                }], [VoiceService.recordingChanged, () => {
                    if (!VoiceService.recording)
                        return settle("listen");
                    pose("listen");
                    say("sttListen", true);
                }], [VoiceService.transcribingChanged, () => {
                    if (!VoiceService.transcribing)
                        return settle("think");
                    pose("think");
                    say("sttThink");
                }], [Harness.isRespondingChanged, () => {
                    if (!Harness.isResponding)
                        return settle("think");
                    pose("think");
                    say("aiThink");
                }], [Harness.responseFinished, () => react("happy:0.6", 3000, "aiDone", 0.4, 0.2)], [Harness.permissionAsked, () => flash("curious", 3200, "aiPerm")], [TodoService.doneChanged, () => {
                    const count = TodoService.done.length, added = count > _doneCount;
                    _doneCount = count;
                    if (!added)
                        return;
                    if (TodoService.list.length > 0 && TodoService.pending.length === 0)
                        react("happy", 3600, "taskAllDone", 0.65, 0.4);
                    else
                        react("happy:0.6", 2800, "taskDone", 0.35, 0.2);
                }], [TimerService.timerFinished, () => react("alert", 3600, "timerDone", 0.1, 0.65)], [NetworkService.activeNetworkChanged, () => {
                    const up = Boolean(NetworkService.activeNetwork);
                    if (up !== _netUp)
                        flash((_netUp = up) ? "happy:0.4" : "sad:0.6", 3000, up ? "netUp" : "netDown");
                }], [BatteryService.isLowAndNotChargingChanged, () => {
                    if (BatteryService.available && BatteryService.isLowAndNotCharging)
                        react("sleepy:0.7", 4200, "lowBattery", -0.3, -0.35);
                }], [BatteryService.isPluggedInChanged, () => {
                    if (BatteryService.available && BatteryService.isPluggedIn)
                        react("happy:0.6", 3200, "pluggedIn", 0.4, 0.15);
                }], [RecordingService.isRecordingChanged, () => RecordingService.isRecording ? flash("alert", 2600, "recStart") : flash("happy:0.4", 2000, "recStop")], [NotesService.lastSavedChanged, () => NotesService.lastSaved && flash("happy:0.4", 2000, "noteSaved")], [PolkitService.activeChanged, () => PolkitService.active && flash("curious", 3200, "polkit")], [ScreenShotService.screenshotCompleted, () => flash("happy:0.6", 2400, "screenshot")], [ScreenShotService.screenshotCancelled, () => flash("sad:0.4", 2000, "ssCancel")], [WallpaperService.currentWallpaperChanged, () => flash("happy:0.6", 2600, "wallpaper")]];
    }

    Component.onDestruction: _hooks.forEach(([signal, fn]) => signal?.disconnect(fn))

    Component.onCompleted: {
        _hooks = hooks();
        _hooks.forEach(([signal, fn]) => signal?.connect(fn));
        _doneCount = TodoService.done.length;
        _notifCount = Notifications.popupList?.length ?? 0;
        _netUp = Boolean(NetworkService.activeNetwork);
        flash("happy:0.6", 3000, "boot");
    }

    onIdleChanged: {
        if (idle) {
            if (rank(emote) <= 1)
                emote = "sleep";
        } else {
            _impV = _impA = 0;
            react("curious:0.8", 2600, "wake", 0.25, 0.25);
        }
    }

    Timer {
        interval: 1200
        repeat: true
        running: !root.idle
        onTriggered: {
            root._lookX = Math.random() * 1.6 - 0.8;
            root._lookY = Math.random() * 0.8 - 0.4;
            interval = 500 + Math.random() * 2200;
        }
    }

    property Timer petTimer: Timer {
        interval: 900
        onTriggered: root.petting = false
    }
    Timer {
        id: emoteTimer
        onTriggered: root.cool()
    }
    Timer {
        id: pokeReset
        interval: 10000
        onTriggered: root._pokes = 0
    }
    Timer {
        id: dragReset
        interval: 18000
        onTriggered: root._drags = 0
    }

    Timer {
        interval: 90
        repeat: true
        running: !root.idle
        onTriggered: {
            root._phase += 0.032;
            root._impV *= 0.995;
            root._impA *= 0.994;
        }
    }

    Timer {
        interval: Mem.options.buddy.idleActMs
        repeat: true
        running: !root.idle
        onTriggered: {
            if (root.panel?.dragging || root.emote)
                return;
            const hr = DateTimeService.hour, temp = WeatherService.weatherData?.temp;
            if (hr >= 2 && hr < 5 && Math.random() < 0.24)
                return root.flash("yawn", 2400, "lateNight");
            if (Math.random() < 0.15 && (temp >= 34 || temp <= 12))
                return root.say(temp >= 34 ? "weatherHot" : "weatherCold");
            const e = root._idleEmotes[Math.floor(Math.random() * root._idleEmotes.length)];
            root.flash(e, 2400, e === "peek" ? "idle" : undefined);
        }
    }

    Connections {
        target: root.panel
        ignoreUnknownSignals: true
        function onDraggingChanged() {
            if (!root.panel?.dragging)
                return root.flash(root._drags > 3 ? "crying" : root.emote.startsWith("angry") ? root.emote : "angry:0.4", 4000);
            dragReset.restart();
            root.react("angry:0.4", 5000, ++root._drags >= 2 ? "dragAnnoyed" : "drag", -0.6, 0.55);
        }
    }

    Connections {
        target: AudioService.sink?.audio ?? null
        ignoreUnknownSignals: true
        function onMutedChanged() {
            const muted = Boolean(AudioService.sink?.audio?.muted);
            root.impulse(muted ? -0.15 : 0.2, 0.15);
            root.flash(muted ? "sad:0.4" : "happy:0.4", 2000, muted ? "mute" : "unmute");
        }
    }
}

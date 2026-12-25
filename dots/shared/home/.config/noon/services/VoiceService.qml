pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common
import qs.common.utils

Singleton {
    id: root

    // --- Configuration ---
    readonly property var _sttCfg: Mem.options.services.stt
    readonly property var _ttsCfg: Mem.options.services.tts
    readonly property var _liveCfg: Mem.options.services.liveVoice

    // --- Socket & Audio ---
    readonly property string socketPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/noon-voice.sock"
    readonly property bool connected: sock.connected
    readonly property PwNode defaultMic: {
        const src = Pipewire.defaultAudioSource;
        return src && !src.isSink ? src : null;
    }
    readonly property string micSource: defaultMic?.name ?? ""

    // --- STT Properties ---
    readonly property string modelsPath: Paths.methods.trim(Paths.standard.share) + "/noon/models/"
    readonly property string modelPath: modelsPath + _sttCfg.modelName
    readonly property var availableModels: modelsFolderList.getArray("fileName")
    readonly property var sttPolicies: ["external", "auto", "local"]
    readonly property string sttPolicy: _sttCfg.policy || "external"
    readonly property string sttProvider: _sttCfg.provider || ""
    property var sttProviders: []
    readonly property var availableSttProviders: {
        const list = ["auto"];
        for (let i = 0; i < sttProviders.length; i++) {
            const p = sttProviders[i];
            if (p && p.enabled && p.adapter_supported && p.id)
                list.push(p.id);
        }
        return list;
    }
    property string activeSttProvider: ""
    property bool sttReady: sttPolicy === "external"
    property bool recording: false
    property bool transcribing: false
    readonly property bool sttActive: recording || transcribing
    readonly property string sttState: recording ? "recording" : transcribing ? "transcribing" : sttReady ? "ready" : "loading"
    property string lastTranscript: ""
    property string sttError: ""
    property int sttPort: 8178
    property bool typeText: false

    // --- TTS Properties ---
    readonly property var ttsModes: ["off", "bubbles"]
    readonly property string ttsMode: _ttsCfg.mode || "off"
    readonly property bool bubblesEnabled: ttsMode === "bubbles"
    readonly property bool ttsEnabled: ttsMode !== "off"
    readonly property var ttsPolicies: ["external", "auto", "local"]
    readonly property string ttsPolicy: _ttsCfg.policy || "auto"
    readonly property string ttsProvider: _ttsCfg.provider || ""
    readonly property string ttsVoice: _ttsCfg.voice || ""
    property var ttsProviders: []
    readonly property var availableTtsProviders: {
        const list = ["auto"];
        for (let i = 0; i < ttsProviders.length; i++) {
            const p = ttsProviders[i];
            if (p && p.enabled && p.adapter_supported && p.id)
                list.push(p.id);
        }
        return list;
    }
    readonly property var availableVoices: {
        const pid = root.liveProvider || root.ttsProvider || "edge_tts";
        for (let i = 0; i < ttsProviders.length; i++) {
            const p = ttsProviders[i];
            if (p && p.id === pid && Array.isArray(p.voices))
                return p.voices;
        }
        return [];
    }
    property string activeTtsProvider: ""
    property bool synthesizing: false
    property bool speaking: false
    readonly property bool ttsActive: synthesizing || speaking
    readonly property string ttsState: synthesizing ? "synthesizing" : speaking ? "speaking" : "ready"
    property string lastSpokenText: ""
    property string ttsError: ""

    // --- Live Voice FSM Properties ---
    readonly property string livePolicy: _liveCfg.policy || "auto"
    readonly property string liveProvider: _liveCfg.provider || ""
    readonly property string liveVoice: _liveCfg.voice || ""
    readonly property string liveLanguage: _liveCfg.language || "en"
    readonly property real liveSpeed: _liveCfg.speed ?? 1.0
    readonly property bool freshSession: _liveCfg.freshSession !== false
    readonly property int restartDelayMs: Math.max(80, _liveCfg.restartDelayMs ?? 250)

    property bool liveActive: false
    property string phase: "idle" // "idle" | "listening" | "transcribing" | "thinking" | "speaking"
    property string lastUserText: ""
    property string lastReplyText: ""
    property string liveError: ""
    property int minSpeechMs: 180
    property int silenceMs: 950

    readonly property bool listening: liveActive && phase === "listening"
    readonly property bool liveTranscribing: liveActive && phase === "transcribing"
    readonly property bool thinking: liveActive && phase === "thinking"
    readonly property bool liveSpeaking: liveActive && phase === "speaking"
    readonly property var exitPhrases: ["bye noon", "by noon", "goodbye noon", "good bye noon", "bye bye noon"]

    property bool _initialized: false
    property bool _cancellingTurn: false
    property var _txQueue: []

    // --- Signals ---
    signal transcribed(string text)
    signal transcriptionFinished(string text)
    signal speechDetected()
    signal sttFailed(string message)

    signal ttsStarted(string text)
    signal ttsFinished()
    signal ttsFailed(string message)

    signal liveStarted()
    signal liveStopped()
    signal exitedByVoice()
    signal turnCompleted(string userText, string replyText)
    signal liveFailed(string message)

    // --- Socket Transport ---
    function _send(obj) {
        if (!sock.connected) {
            if (root._txQueue.length < 16)
                root._txQueue.push(obj);
            return;
        }
        sock.write(JSON.stringify(obj) + "\n");
        sock.flush();
    }

    function _flushQueue() {
        if (!sock.connected || root._txQueue.length === 0)
            return;
        const q = root._txQueue;
        root._txQueue = [];
        for (let i = 0; i < q.length; i++)
            root._send(q[i]);
    }

    function refreshProviders() {
        _send({ cmd: "providers" });
    }

    // --- STT API ---
    function _sttBasePayload(cmd) {
        const p = {
            cmd: cmd,
            lang: _sttCfg.language || "en",
            port: root.sttPort,
            vk_device: _sttCfg.vulkanDevice ?? "0",
            model: root.modelPath,
            policy: root.sttPolicy
        };
        if (root.sttProvider && root.sttProvider !== "auto")
            p.provider = root.sttProvider;
        if (root.micSource)
            p.source = root.micSource;
        return p;
    }

    function ensureSttServer() {
        _send(_sttBasePayload("stt.ensure_server"));
    }

    function stopSttServer() {
        _send({ cmd: "stt.stop_server" });
    }

    function startDictation() {
        if (root.recording)
            return;
        root.sttError = "";
        root.transcribing = false;
        root.recording = true;
        const p = { cmd: "stt.start" };
        if (root.micSource)
            p.source = root.micSource;
        _send(p);
    }

    function stopDictation() {
        if (!root.recording)
            return;
        root.recording = false;
        root.transcribing = true;
        const p = _sttBasePayload("stt.stop");
        p.copy = Boolean(_sttCfg.copyToClipboard);
        p.type = Boolean(root.typeText);
        _send(p);
    }

    function toggleDictation() {
        root.recording ? root.stopDictation() : root.startDictation();
    }

    function cancelStt() {
        root.recording = false;
        root.transcribing = false;
        _send({ cmd: "stt.cancel" });
    }

    // --- TTS API ---
    function speak(text, opts) {
        const cleaned = String(text ?? "").trim();
        if (!cleaned)
            return;
        const o = opts ?? ({});
        root.ttsError = "";
        root.lastSpokenText = cleaned;
        root.synthesizing = true;
        root.speaking = false;
        const effProvider = o.provider !== undefined ? o.provider : root.ttsProvider;
        const effVoice = o.voice !== undefined ? o.voice : root.ttsVoice;
        const payload = {
            cmd: "tts.speak",
            text: cleaned,
            lang: o.lang ?? _ttsCfg.language ?? "en",
            speed: Number(o.speed ?? _ttsCfg.speed ?? 1.0),
            policy: o.policy ?? root.ttsPolicy
        };
        if (effProvider && effProvider !== "auto")
            payload.provider = effProvider;
        if (effVoice)
            payload.voice = effVoice;
        _send(payload);
    }

    function stopSpeaking() {
        root.synthesizing = false;
        root.speaking = false;
        _send({ cmd: "tts.stop" });
    }

    function toggleSpeak(text, opts) {
        root.ttsActive ? root.stopSpeaking() : root.speak(text, opts);
    }

    // --- Live Voice FSM API ---
    function _liveSpeechOpts() {
        return {
            policy: root.livePolicy,
            provider: root.liveProvider,
            voice: root.liveVoice,
            lang: root.liveLanguage,
            speed: root.liveSpeed
        };
    }

    function _isExitPhrase(text) {
        const norm = String(text ?? "").toLowerCase().replace(/[^a-z0-9\s]/g, "").replace(/\s+/g, " ").trim();
        return root.exitPhrases.includes(norm);
    }

    function stripForSpeech(text) {
        let s = String(text ?? "");
        s = s.replace(/```[\s\S]*?```/g, " ");
        s = s.replace(/\[([^\]]+)\]\([^)]+\)/g, "$1");
        s = s.replace(/`([^`]*)`/g, "$1");
        s = s.replace(/^#{1,6}\s+/gm, "");
        s = s.replace(/^\s*>\s?/gm, "");
        s = s.replace(/^\s*[-*+]\s+/gm, "");
        s = s.replace(/[*_~]+/g, "");
        return s.replace(/\s+/g, " ").trim();
    }

    function _lastAssistantText() {
        const live = String(Harness.liveContent || "").trim();
        if (live)
            return live;
        const ids = Harness.messageIDs || [];
        for (let i = ids.length - 1; i >= 0; i--) {
            const msg = Harness.messageByID[ids[i]];
            if (msg && msg.role === "assistant") {
                const raw = String(msg.rawContent || msg.content || "").trim();
                if (raw)
                    return raw;
            }
        }
        return "";
    }

    function _transition(nextPhase) {
        restartTimer.stop();
        root.phase = nextPhase;
    }

    function _enterListening() {
        if (!root.liveActive)
            return;
        if (root.ttsActive) {
            restartTimer.restart();
            return;
        }
        _transition("listening");
        if (!root.recording && !root.transcribing) {
            root.recording = true;
            const p = _sttBasePayload("stt.listen");
            p.silence_ms = root.silenceMs;
            p.min_speech_ms = root.minSpeechMs;
            _send(p);
        }
    }

    function _scheduleListening(delayMs) {
        if (!root.liveActive)
            return;
        restartTimer.interval = delayMs ?? root.restartDelayMs;
        restartTimer.restart();
    }

    function _failLive(message) {
        if (!root.liveActive)
            return;
        const msg = String(message || "Live voice error");
        root.liveError = msg;
        root.liveFailed(msg);
        NoonUtils.toast({
            id: 42,
            header: qsTr("Live Voice"),
            content: msg,
            icon: "error"
        });
        root.stopLive();
    }

    function startLive(opts) {
        const o = opts ?? ({});
        const useFresh = o.freshSession !== undefined ? Boolean(o.freshSession) : root.freshSession;
        root.liveError = "";
        root.lastUserText = "";
        root.lastReplyText = "";
        restartTimer.stop();

        if (root.ttsActive)
            root.stopSpeaking();
        if (root.sttActive)
            root.cancelStt();
        if (useFresh)
            Harness.newSession();

        root.liveActive = true;
        root.liveStarted();
        _enterListening();
    }

    function stopLive() {
        if (!root.liveActive && root.phase === "idle")
            return;
        root.liveActive = false;
        _transition("idle");
        if (root.sttActive)
            root.cancelStt();
        if (root.ttsActive)
            root.stopSpeaking();
        root.liveStopped();
    }

    function toggleLive(opts) {
        root.liveActive ? root.stopLive() : root.startLive(opts);
    }

    function exitByVoice() {
        if (!root.liveActive)
            return;
        root._cancellingTurn = true;
        if (Harness.isResponding)
            Harness.stop();
        root._cancellingTurn = false;
        WakeWordService.playExitChime();
        root.exitedByVoice();
        root.stopLive();
    }

    function submitTurn() {
        if (!root.liveActive || root.phase !== "listening" || !root.recording)
            return;
        _send({ cmd: "stt.submit" });
    }

    function interruptLive() {
        if (!root.liveActive || root.phase !== "speaking")
            return;
        if (root.ttsActive)
            root.stopSpeaking();
        _scheduleListening(120);
    }

    function cancelTurn() {
        if (!root.liveActive || root.phase !== "thinking")
            return;
        root._cancellingTurn = true;
        if (Harness.isResponding)
            Harness.stop();
        root._cancellingTurn = false;
        _scheduleListening(150);
    }

    function handleSttToggle() {
        if (!root.liveActive) {
            root.toggleDictation();
            return;
        }
        if (root.phase === "listening")
            root.submitTurn();
        else if (root.phase === "speaking")
            root.interruptLive();
    }

    // --- Event Dispatcher ---
    function _onEventLine(line) {
        const raw = line.trim();
        if (!raw)
            return;
        let ev;
        try {
            ev = JSON.parse(raw);
        } catch (e) {
            return;
        }
        if (!ev || typeof ev.event !== "string")
            return;

        switch (ev.event) {
        case "ready":
            if (ev.state) {
                root.recording = Boolean(ev.state.recording);
                root.transcribing = Boolean(ev.state.transcribing);
                root.synthesizing = Boolean(ev.state.synthesizing);
                root.speaking = Boolean(ev.state.speaking);
            }
            if (root.sttPolicy === "external")
                root.sttReady = true;
            else if (_sttCfg.autoStartServer)
                root.ensureSttServer();
            root._flushQueue();
            break;

        case "providers":
        case "status":
            if (Array.isArray(ev.stt))
                root.sttProviders = ev.stt;
            if (Array.isArray(ev.tts))
                root.ttsProviders = ev.tts;
            break;

        case "stt.listening":
            root.recording = true;
            root.transcribing = false;
            break;

        case "stt.speech_start":
            root.speechDetected();
            break;

        case "stt.transcribing":
            root.recording = false;
            root.transcribing = true;
            if (root.liveActive && root.phase === "listening")
                root._transition("transcribing");
            break;

        case "stt.transcribed":
            root.recording = false;
            root.transcribing = false;
            root.sttReady = true;
            if (ev.provider)
                root.activeSttProvider = String(ev.provider);
            {
                const text = String(ev.text ?? "").trim();
                if (text) {
                    root.lastTranscript = text;
                    root.transcribed(text);
                }
                root.transcriptionFinished(text);
                if (root.liveActive && (root.phase === "listening" || root.phase === "transcribing")) {
                    if (!text) {
                        root._scheduleListening();
                    } else if (root._isExitPhrase(text)) {
                        root.exitByVoice();
                    } else {
                        root.lastUserText = text;
                        root._transition("thinking");
                        Harness.sendUserMessage(text);
                    }
                }
            }
            break;

        case "stt.cancelled":
            root.recording = false;
            root.transcribing = false;
            break;

        case "stt.error":
            root.recording = false;
            root.transcribing = false;
            root.sttError = String(ev.message ?? "STT error");
            root.sttFailed(root.sttError);
            if (root.liveActive && (root.phase === "listening" || root.phase === "transcribing"))
                root._failLive(root.sttError);
            break;

        case "stt.server":
            root.sttReady = Boolean(ev.ready);
            if (ev.error) {
                root.sttError = String(ev.error);
                root.sttFailed(root.sttError);
            }
            break;

        case "tts.synthesizing":
            root.synthesizing = true;
            root.speaking = false;
            break;

        case "tts.speaking":
            if (ev.provider)
                root.activeTtsProvider = String(ev.provider);
            root.synthesizing = false;
            root.speaking = true;
            root.ttsStarted(root.lastSpokenText);
            break;

        case "tts.finished":
            root.synthesizing = false;
            root.speaking = false;
            root.ttsFinished();
            if (root.liveActive && root.phase === "speaking")
                root._scheduleListening();
            break;

        case "tts.stopped":
            root.synthesizing = false;
            root.speaking = false;
            break;

        case "tts.error":
            root.synthesizing = false;
            root.speaking = false;
            root.ttsError = String(ev.message ?? "TTS error");
            root.ttsFailed(root.ttsError);
            if (root.liveActive && root.phase === "speaking")
                root._failLive(root.ttsError);
            break;
        }
    }

    // --- Policy / Mode Reactive Watchers ---
    onSttPolicyChanged: {
        if (!_initialized)
            return;
        if (root.sttPolicy === "external") {
            root.sttReady = true;
            stopSttServer();
        } else if (_sttCfg.autoStartServer) {
            ensureSttServer();
        }
        refreshProviders();
    }

    onModelPathChanged: {
        if (!_initialized || !modelPath || root.sttPolicy === "external")
            return;
        stopSttServer();
        if (_sttCfg.autoStartServer)
            ensureSttServer();
    }

    onTtsPolicyChanged: {
        if (!_initialized)
            return;
        refreshProviders();
    }

    onTtsModeChanged: {
        if (!_initialized)
            return;
        if (root.ttsMode === "off" && root.ttsActive && !root.liveActive)
            stopSpeaking();
    }

    Component.onCompleted: {
        _initialized = true;
    }

    Component.onDestruction: {
        if (sock.connected)
            _send({ cmd: "shutdown" });
        daemonProc.running = false;
    }

    // --- Timers, Daemon Process, Socket & Harness Hook ---
    Timer {
        id: restartTimer
        interval: root.restartDelayMs
        onTriggered: root._enterListening()
    }

    Timer {
        id: reconnectTimer
        interval: 400
        repeat: true
        running: !sock.connected
        onTriggered: {
            if (!sock.connected)
                sock.connected = true;
        }
    }

    Timer {
        id: daemonRespawnTimer
        interval: 1000
        onTriggered: {
            if (!daemonProc.running)
                daemonProc.running = true;
        }
    }

    property Process daemonProc: Process {
        running: true
        command: ["python3", Paths.scripts.voice, "serve", "--socket", root.socketPath]
        onExited: {
            root.recording = false;
            root.transcribing = false;
            root.synthesizing = false;
            root.speaking = false;
            daemonRespawnTimer.restart();
        }
    }

    property Socket sock: Socket {
        path: root.socketPath
        connected: true
        parser: SplitParser {
            splitMarker: "\n"
            onRead: line => root._onEventLine(line)
        }
        onConnectionStateChanged: {
            if (connected)
                root._flushQueue();
        }
    }

    property PwObjectTracker _tracker: PwObjectTracker {
        objects: root.defaultMic ? [root.defaultMic] : []
    }

    readonly property FolderListModel modelsFolderList: FolderListModel {
        folder: "file://" + root.modelsPath
        nameFilters: ["*.bin"]
    }

    Connections {
        target: Harness
        function onResponseFinished() {
            if (!root.liveActive || root.phase !== "thinking" || root._cancellingTurn)
                return;
            const spoken = root.stripForSpeech(root._lastAssistantText());
            root.lastReplyText = spoken;
            root.turnCompleted(root.lastUserText, spoken);
            if (!spoken) {
                root._scheduleListening();
                return;
            }
            root._transition("speaking");
            root.speak(spoken, root._liveSpeechOpts());
        }
    }
}

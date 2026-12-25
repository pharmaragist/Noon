pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property var _cfg: Mem.options.services.wakeWord
    readonly property bool enabled: _cfg ? (_cfg.enabled !== false) : true
    readonly property var phrases: _cfg?.phrases ?? ["hey noon", "ok noon", "okay noon"]
    readonly property var exitPhrases: ["bye noon", "goodbye noon"]
    readonly property bool chime: _cfg ? (_cfg.chime !== false) : true
    readonly property real threshold: _cfg?.threshold ?? 0.12
    readonly property real boost: _cfg?.boost ?? 2.4
    readonly property int cooldownMs: Math.max(500, _cfg?.cooldownMs ?? 2500)

    readonly property bool monitorExit: VoiceService.thinking || VoiceService.liveSpeaking
    readonly property bool monitorWake: !VoiceService.liveActive && !VoiceService.sttActive && !VoiceService.ttsActive
    readonly property string listenMode: monitorExit ? "exit" : "wake"
    readonly property bool shouldListen: enabled && (monitorWake || monitorExit) && !restarting

    readonly property var listenCommand: {
        const kwList = [];
        const src = root.listenMode === "exit" ? root.exitPhrases : (root.phrases || []);
        for (let i = 0; i < src.length; i++) {
            const p = String(src[i] ?? "").trim();
            if (p)
                kwList.push(p);
        }
        const args = [
            "python3", Paths.scripts.wake, "listen",
            "--replace",
            "--keywords", kwList.length > 0 ? kwList.join(",") : "hey noon,ok noon",
            "--threshold", String(root.threshold),
            "--boost", String(root.boost),
            "--cooldown", String(root.cooldownMs / 1000.0)
        ];
        if (VoiceService.micSource)
            args.push("--source", VoiceService.micSource);
        if (root.chime && root.listenMode === "wake")
            args.push("--chime");
        return args;
    }

    property bool listening: false
    property string lastKeyword: ""
    property string lastError: ""
    property bool restarting: false
    property bool ready: false
    property bool backingOff: false

    signal detected(string keyword)
    signal exitDetected(string keyword)

    function _scheduleRestart(delayMs) {
        if (!root.ready)
            return;
        root.restarting = true;
        restartTimer.interval = delayMs ?? 350;
        restartTimer.restart();
    }

    function setEnabled(val) {
        if (Mem.options.services.wakeWord)
            Mem.options.services.wakeWord.enabled = Boolean(val);
    }

    function toggle() {
        setEnabled(!root.enabled);
    }

    function playChime() {
        _chimeProc.running = false;
        _chimeProc.command = ["python3", Paths.scripts.wake, "chime"];
        _chimeProc.running = true;
    }

    function playExitChime() {
        if (!root.chime)
            return;
        _chimeProc.running = false;
        _chimeProc.command = ["python3", Paths.scripts.wake, "chime", "--down"];
        _chimeProc.running = true;
    }

    Component.onCompleted: {
        root.ready = true;
    }

    onMonitorWakeChanged: {
        if (root.monitorWake && root.enabled)
            root._scheduleRestart(400);
    }

    onMonitorExitChanged: {
        if (root.monitorExit && root.enabled)
            root._scheduleRestart(150);
    }

    onListenCommandChanged: {
        if (root.ready && root.enabled && (root.monitorWake || root.monitorExit))
            root._scheduleRestart(150);
    }

    Timer {
        id: restartTimer
        interval: 350
        onTriggered: root.restarting = false
    }

    Timer {
        id: crashBackoffTimer
        interval: 3000
        onTriggered: root.backingOff = false
    }

    property Process _chimeProc: Process {}

    property Process _proc: Process {
        running: root.ready && root.shouldListen && !root.backingOff
        command: root.listenCommand

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const raw = line.trim();
                if (!raw)
                    return;
                try {
                    const ev = JSON.parse(raw);
                    if (ev && ev.event === "wake") {
                        const kw = String(ev.keyword || "");
                        root.lastKeyword = kw;
                        if (root.listenMode === "exit")
                            root.exitDetected(kw);
                        else
                            root.detected(kw);
                    }
                } catch (e) {}
            }
        }

        stderr: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const msg = line.trim();
                if (!msg)
                    return;
                if (msg === "[wake_engine] listening") {
                    root.listening = true;
                    root.lastError = "";
                    return;
                }
                if (msg.startsWith("[wake_engine]"))
                    return;
                root.lastError = msg;
            }
        }

        onExited: code => {
            root.listening = false;
            if (root.shouldListen && code !== 0) {
                root.backingOff = true;
                crashBackoffTimer.restart();
            }
        }
    }
}

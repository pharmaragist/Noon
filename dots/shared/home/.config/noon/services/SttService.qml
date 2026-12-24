pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common
import qs.common.utils

Singleton {
    id: root

    readonly property var _cfg: Mem.options.services.stt
    readonly property PwNode defaultMic: {
        const src = Pipewire.defaultAudioSource;
        return src && !src.isSink ? src : null;
    }
    readonly property string modelsPath: Paths.methods.trim(Paths.standard.share) + "/noon/models/"
    readonly property string micSource: defaultMic?.name ?? ""
    readonly property string modelPath: modelsPath + _cfg.modelName

    readonly property var availableModels: modelsFolderList.getArray("fileName")
    readonly property var policies: ["external", "auto", "local"]
    readonly property string policy: _cfg.policy || "external"
    readonly property string provider: _cfg.provider || ""
    property var providers: []
    readonly property var availableProviders: {
        const list = ["auto"];
        for (let i = 0; i < providers.length; i++) {
            const p = providers[i];
            if (p && p.enabled && p.adapter_supported && p.id)
                list.push(p.id);
        }
        return list;
    }
    property string activeProvider: ""

    property bool ready: false
    property bool recording: false
    property bool transcribing: false
    readonly property bool active: recording || transcribing
    readonly property string state: recording ? "recording" : transcribing ? "transcribing" : ready ? "ready" : "loading"

    property string lastText: ""
    property string lastError: ""
    property int port: 8178
    property bool typeText: false
    property bool _initialized: false
    property string _serverAction: ""

    onModelPathChanged: {
        if (!_initialized || !modelPath || root.policy === "external")
            return;
        _cfg.autoStartServer ? restartServer() : stopServer();
    }

    onPolicyChanged: {
        if (!_initialized)
            return;
        if (root.policy === "external") {
            root.ready = true;
            stopServer();
        } else if (_cfg.autoStartServer) {
            ensureServer();
        }
        refreshProviders();
    }

    signal transcribed(string text)
    signal failed(string message)

    function _serverArgs(action) {
        const args = [
            "python3", Paths.scripts.stt, action,
            "--lang", _cfg.language,
            "--port", String(root.port),
            "--vk-device", _cfg.vulkanDevice,
            "--model", root.modelPath,
            "--policy", root.policy
        ];
        if (root.provider && root.provider !== "auto")
            args.push("--provider", root.provider);
        return args;
    }

    function _handleStderr(line) {
        const msg = line.trim();
        if (!msg)
            return;
        const m = msg.match(/^\[stt_engine\]\s+transcribed via\s+(\S+)/);
        if (m) {
            root.activeProvider = m[1];
            return;
        }
        if (msg.startsWith("[stt_engine]"))
            return;
        root.lastError = msg;
        root.failed(msg);
    }

    function refreshProviders() {
        _statusBuf = "";
        _statusProc.running = false;
        _statusProc.command = ["python3", Paths.scripts.python + "/stt_providers.py", "status", "--json"];
        _statusProc.running = true;
    }

    function _run(args) {
        _proc.running = false;
        _proc.command = args;
        _proc.running = true;
    }

    function _runServer(action, args) {
        _serverProc.running = false;
        root._serverAction = action;
        root.ready = false;
        _serverProc.command = args;
        _serverProc.running = true;
    }

    function ensureServer() {
        if (_serverProc.running && _serverAction === "ensure-server")
            return;
        _runServer("ensure-server", _serverArgs("ensure-server"));
    }

    function stopServer() {
        _runServer("stop-server", ["python3", Paths.scripts.stt, "stop-server"]);
    }

    function restartServer() {
        _runServer("restart", ["sh", "-c", 'python3 "$1" stop-server && python3 "$1" ensure-server --lang "$2" --port "$3" --vk-device "$4" --model "$5"', "_", Paths.scripts.stt, _cfg.language, String(root.port), _cfg.vulkanDevice, root.modelPath]);
    }

    function start() {
        if (root.recording)
            return;
        root.lastError = "";
        root.transcribing = false;
        root.recording = true;
        const args = ["python3", Paths.scripts.stt, "start"];
        if (root.micSource)
            args.push("--source", root.micSource);
        _run(args);
    }

    function stop() {
        if (!root.recording)
            return;
        root.recording = false;
        root.transcribing = true;
        const args = _serverArgs("stop");
        if (_cfg.copyToClipboard)
            args.push("--copy");
        if (root.typeText)
            args.push("--type");
        _run(args);
    }

    function toggle() {
        root.recording ? root.stop() : root.start();
    }

    function cancel() {
        root.recording = false;
        root.transcribing = false;
        _run(["python3", Paths.scripts.stt, "cancel"]);
    }

    function clear() {
        root.lastText = "";
        root.lastError = "";
    }

    Component.onCompleted: {
        _initialized = true;
        refreshProviders();
        if (root.policy === "external") {
            root.ready = true;
        } else if (_cfg.autoStartServer) {
            root.ensureServer();
        }
    }

    property string _statusBuf: ""

    property Process _statusProc: Process {
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                root._statusBuf += line + "\n";
            }
        }
        onExited: code => {
            if (code !== 0)
                return;
            try {
                const parsed = JSON.parse(root._statusBuf);
                if (Array.isArray(parsed))
                    root.providers = parsed;
            } catch (e) {}
        }
    }

    property PwObjectTracker _tracker: PwObjectTracker {
        objects: root.defaultMic ? [root.defaultMic] : []
    }

    property Process _serverProc: Process {
        stderr: SplitParser {
            splitMarker: "\n"
            onRead: line => root._handleStderr(line)
        }
        onExited: code => {
            if (root.policy === "external") {
                root.ready = true;
                return;
            }
            root.ready = code === 0 && root._serverAction !== "stop-server";
        }
    }

    property Process _proc: Process {
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                const text = line.trim();
                if (!text)
                    return;
                root.lastText = text;
                root.transcribed(text);
            }
        }
        stderr: SplitParser {
            splitMarker: "\n"
            onRead: line => root._handleStderr(line)
        }
        onExited: code => {
            if (root.recording && code !== 0)
                root.recording = false;
            if (root.transcribing) {
                root.transcribing = false;
                if (code === 0)
                    root.ready = true;
                root.refreshProviders();
            }
        }
    }

    readonly property FolderListModel modelsFolderList: FolderListModel {
        folder: "file://" + root.modelsPath
        nameFilters: ["*.bin"]
    }
}

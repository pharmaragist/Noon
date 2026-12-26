pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.common.utils
import qs.common.functions
import qs.common.widgets

Singleton {
    id: root

    signal responseFinished
    signal permissionAsked(string title)

    readonly property bool isResponding: requester.running
    readonly property var opts: Mem.options
    readonly property var states: Mem.states
    readonly property string backend: states.backend ?? "opencode"
    property var availableBackends: [root.backend]
    property var capabilities: ({})
    readonly property var _bState: (states.backendState && states.backendState[root.backend]) ? states.backendState[root.backend] : ({})
    readonly property string currentSessionId: _bState.sessionId ?? ""
    readonly property var tokenCount: _bState.tokens ?? ({ input: -1, output: -1, total: -1 })
    property var modelList: []
    property var modelNames: ({})
    readonly property string currentModelId: _bState.model ?? ""
    readonly property string currentModelName: root.modelDisplayName(root.currentModelId)
    readonly property string currentEffortId: _bState.effort ?? ""
    readonly property string currentAgentId: _bState.agent ?? "plan"
    property var skills: []
    readonly property real fontScale: opts.fontScale ?? 1.0
    readonly property font chatFont: Fonts.request("reading", Fonts.sizes.verylarge * root.fontScale)
    readonly property string baseCmd: Paths.scripts.harness
    readonly property string socketPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/noon-harness.sock"
    readonly property int maxLoadedMessages: 200
    readonly property var bridgeEnv: ({
            "NOON_HARNESS_BACKEND": root.backend,
            "SESSION_DIR": root.opts.sessionDir,
            "XDG_CONFIG_HOME": root.sideConfigHome
        })
    readonly property string sideConfigHome: root.cleanDir(root.opts.sessionDir) + "/config"
    readonly property int chatBatch: Math.max(1, Math.min(50, opts?.recallLimit ?? 10))
    readonly property var effortList: ["minimal", "low", "medium", "high", "xhigh"]
    readonly property var modeFallback: ["build", "plan"]

    property string liveContent: ""
    property string liveThinkText: ""
    property bool liveThinking: false
    property bool liveDone: false
    property var sessions: []
    property var effortOptions: []
    property var modeOptions: []
    property var contextUsage: null
    readonly property int contextPercent: {
        const cu = root.contextUsage;
        return (cu && cu.size > 0) ? Math.min(100, Math.max(0, Math.round(100 * cu.used / cu.size))) : -1;
    }
    property var turnCost: null
    property var quota: null
    readonly property var activeQuotaBucket: root._pickActiveQuotaBucket()
    property var pendingPermission: null
    property var pendingElicitation: null
    property bool autoApproveSession: false
    property var messageIDs: []
    property var messageQueue: []
    property var messageByID: ({})
    property bool hasMoreMessages: false
    property bool loadingMoreMessages: false
    property bool loadingMessages: false
    property int chatOffset: 0

    property var _idsBuf: []
    property bool _idsDirty: false
    property var _pendingSend: []
    property var _pendingAnnotations: []
    property bool _waitingForScreenshot: false
    property bool _sessDirty: false
    property string _loadingSession: ""
    property int _idSeq: 0
    property int _liveCount: 0
    property int _restartCount: 0
    property var _byRemoteId: ({})
    property var _cwdBySession: ({})
    property var _permQueue: []
    property var _permMsgIds: []
    property var _permDialog: null
    property var _pendingAttachments: []
    property string _lastCompactionPhase: ""
    property bool _bridgeReady: false
    property bool _restartingMcp: false
    property int _chatToken: 0
    property int _moreToken: 0
    property int _moreOffsetAtStart: 0
    property string _moreSessionAtStart: ""
    property var _moreDoneCb: null

    Component.onCompleted: {
        root._fetchBackends();
        root.setupPersonality();
        root._ensureDaemonAndConnect();
    }

    onOptsChanged: root.maybePreload()
    onSessionsChanged: root._rebuildCwdMap()
    onBackendChanged: root._reloadForBackend()

    onPermissionAsked: text => {
        if (Globals.main.sidebar.selectedCategory === "AI")
            return;
        const p = root.pendingPermission;
        const rid = p ? p.reqId : "";
        const options = p && Array.isArray(p.options) ? p.options : [];
        if (options.length > 0) {
            root._showPermissionOptions(text, rid, options);
            return;
        }
        NoonUtils.requestDialog("assure", {
            title: "Permission Request",
            description: text,
            acceptText: "Accept",
            onAccepted: () => root.resolvePermission(rid, true),
            onCanceled: () => root.resolvePermission(rid, false)
        });
    }

    function maybePreload() {
        if (root._bridgeReady && (root.opts.preloadMessages ?? false) && root.currentSessionId && root.messageIDs.length === 0 && !root.loadingMessages)
            root.loadChat(root.currentSessionId);
    }

    function _fetchBackends() {
        NoonUtils.inlineStdProc([root.baseCmd, "backends"], text => {
            try {
                const parsed = JSON.parse(text);
                if (Array.isArray(parsed) && parsed.length > 0)
                    root.availableBackends = parsed;
            } catch (e) {
                console.warn("harness backends parse error:", e);
            }
        });
    }

    function _patchBackendState(patch) {
        const all = Object.assign({}, states.backendState ?? {});
        all[root.backend] = Object.assign({}, all[root.backend] ?? {}, patch);
        states.backendState = all;
    }

    function backendIcon(name) {
        const b = name || root.backend;
        const map = states.backendIcons ?? {};
        return "file://" + Paths.shellDir + "/assets/icons/" + (map[b] ?? "opencode.svg");
    }

    function modelIcon(modelId) {
        const m = String(modelId ?? root.currentModelId ?? "").toLowerCase();
        if (!m)
            return root.backendIcon(root.backend);
        const prefixes = [
            ["claude", "claude"],
            ["anthropic", "anthropic"],
            ["gemini", "gemini"],
            ["google", "google"],
            ["gpt", "openai"],
            ["openai", "openai"],
            ["o1", "openai"],
            ["o3", "openai"],
            ["o4", "openai"],
            ["qwen", "qwen"],
            ["deepseek", "deepseek"],
            ["llama", "meta"],
            ["meta", "meta"],
            ["mistral", "mistral"],
            ["grok", "grok"],
            ["xai", "xai"],
            ["cohere", "cohere"],
            ["perplexity", "perplexity"],
            ["kimi", "moonshot"],
            ["moonshot", "moonshot"],
            ["minimax", "minimax"],
            ["glm", "zhipu"],
            ["zhipu", "zhipu"],
            ["nvidia", "nvidia"],
            ["gemma", "google"]
        ];
        for (const [prefix, file] of prefixes) {
            if (m.includes(prefix))
                return "file://" + Paths.shellDir + "/assets/icons/models/" + file + ".svg";
        }
        return root.backendIcon(root.backend);
    }

    function modelDisplayName(modelId) {
        const id = String(modelId ?? root.currentModelId ?? "");
        if (!id)
            return "";
        if (root.modelNames && root.modelNames[id])
            return root.modelNames[id];
        const slash = id.indexOf("/");
        return slash >= 0 ? id.slice(slash + 1) : id;
    }

    function formatResetDuration(iso) {
        if (!iso)
            return "";
        const target = Date.parse(iso);
        if (isNaN(target))
            return "";
        const diffMs = target - Date.now();
        if (diffMs <= 0)
            return "";
        const mins = Math.floor(diffMs / 60000);
        const hours = Math.floor(mins / 60);
        const days = Math.floor(hours / 24);
        if (days >= 1)
            return days + "d";
        if (hours >= 1)
            return hours + "h";
        if (mins >= 1)
            return mins + "m";
        return "<1m";
    }

    function _pickActiveQuotaBucket() {
        const q = root.quota;
        if (!q || !Array.isArray(q.groups) || q.groups.length === 0)
            return null;
        const curName = (root.currentModelName || "").toLowerCase();
        const curId = (root.currentModelId || "").toLowerCase();
        let group = null;
        for (const g of q.groups) {
            const models = Array.isArray(g?.models) ? g.models : [];
            if (curName && models.some(m => String(m).toLowerCase() === curName || curName.includes(String(m).toLowerCase()))) {
                group = g;
                break;
            }
        }
        if (!group && (curId || curName)) {
            const probe = curId + " " + curName;
            for (const g of q.groups) {
                const gn = String(g?.name ?? "").toLowerCase();
                if ((probe.includes("claude") || probe.includes("gpt") || probe.includes("openai")) && (gn.includes("claude") || gn.includes("gpt"))) {
                    group = g;
                    break;
                }
                if ((probe.includes("gemini") || probe.includes("orchestrator")) && gn.includes("gemini")) {
                    group = g;
                    break;
                }
            }
        }
        group = group ?? q.groups[0];
        const buckets = Array.isArray(group?.buckets) ? group.buckets.filter(b => b && typeof b.remaining === "number") : [];
        if (buckets.length === 0)
            return null;
        let best = buckets[0];
        for (let i = 1; i < buckets.length; i++) {
            if (buckets[i].remaining < best.remaining)
                best = buckets[i];
        }
        return {
            groupName: String(group?.name ?? ""),
            id: String(best.id ?? ""),
            name: String(best.name ?? ""),
            window: String(best.window ?? ""),
            remaining: best.remaining,
            percent: Math.max(0, Math.min(100, Math.round(best.remaining * 100))),
            resetAt: String(best.resetAt ?? ""),
            resetShort: root.formatResetDuration(String(best.resetAt ?? "")),
            buckets: buckets
        };
    }

    function reload() {
        root.settleTurn();
        root.pendingPermission = null;
        root.pendingElicitation = null;
        root.contextUsage = null;
        root.turnCost = null;
        root.quota = null;
        root.modelList = [];
        root.modelNames = ({});
        root.effortOptions = [];
        root.modeOptions = [];
        root._fetchBackends();
        if (mcpProc.running) {
            root._restartingMcp = true;
            mcpProc.running = false;
        } else {
            mcpProc.running = true;
        }
        if (root._bridgeReady) {
            root.acpWrite(root.currentSessionId ? root.sessionCmd("sync") : { "cmd": "sync" });
            root.acpWrite({ "cmd": "list", "cwd": root.cleanDir("") });
            root.acpWrite({ "cmd": "skills" });
        }
        root.addMessage(`Reloaded ${root.backend} (sessions, skills, models, MCP)`, "interface");
    }

    function switchBackend(name) {
        if (!name || name === root.backend)
            return;
        root.states.backend = name;
    }

    function _reloadForBackend() {
        root._bridgeReady = false;
        root.clearMessages();
        root.sessions = [];
        root.skills = [];
        root.effortOptions = [];
        root.modeOptions = [];
        root.capabilities = ({});
        root.contextUsage = null;
        root.turnCost = null;
        root.quota = null;
        root.modelList = [];
        root.modelNames = ({});
        root._restartCount = 0;
        root.setupPersonality();
        if (bridgeSock.connected) {
            root.acpWrite({ cmd: "backend", backend: root.backend });
        } else {
            root._ensureDaemonAndConnect();
        }
    }

    function _spawnDaemon() {
        const env = Object.keys(root.bridgeEnv).map(k => k + "=" + root.bridgeEnv[k]);
        Quickshell.execDetached(["setsid", "-f", "env"].concat(env, [root.baseCmd, "--backend", root.backend, "daemon", "--socket", root.socketPath]));
    }

    function _ensureDaemonAndConnect() {
        if (bridgeSock.connected)
            return;
        root._spawnDaemon();
        reconnectTimer.start();
    }

    function setupPersonality() {
        root.syncSystemPrompt();
    }

    function syncSystemPrompt() {
        NoonUtils.inlineStdProc([root.baseCmd, "--backend", root.backend, "sync-config"], text => {
            if (text !== "ok")
                root.addMessage("Error: sidebar config sync failed (" + text + ")", "interface");
        });
    }

    function _newId() {
        root._idSeq += 1;
        return "m" + root._idSeq.toString(36);
    }

    function idForMessage(message) {
        return root._newId();
    }

    function plainMessage(fields) {
        return {
            "role": fields.role ?? "",
            "content": fields.content ?? "",
            "thinkText": fields.thinkText ?? "",
            "rawContent": fields.rawContent ?? "",
            "model": fields.model ?? "",
            "thinking": fields.thinking ?? false,
            "done": fields.done ?? true,
            "queued": fields.queued ?? false,
            "tools": fields.tools ?? [],
            "annotationSources": fields.annotationSources ?? [],
            "attachments": fields.attachments ?? [],
            "visibleToUser": fields.visibleToUser ?? true,
            "functionPending": fields.functionPending ?? false,
            "widgetType": fields.widgetType ?? ""
        };
    }

    function scheduleIdsFlush() {
        if (!root._idsDirty) {
            root._idsDirty = true;
            NoonUtils.inlineTimer(root._flushIds, 0);
        }
    }

    function _flushIds() {
        root._idsDirty = false;
        root.messageIDs = root._idsBuf.slice();
    }

    function _commit(id, next) {
        const map = Object.assign({}, root.messageByID);
        map[id] = next;
        root.messageByID = map;
        if (requester.messageId === id)
            requester.message = next;
    }

    function updateMessage(id, mutate) {
        const cur = root.messageByID[id];
        if (!cur)
            return null;
        const next = Object.assign({}, cur);
        mutate(next);
        root._commit(id, next);
        return next;
    }

    function touchMessage(msg) {
        const id = msg ? msg._id : "";
        if (!id || !root.messageByID[id])
            return "";
        root._commit(id, Object.assign({}, msg));
        return id;
    }

    function _drop(id) {
        const m = root.messageByID[id];
        if (m && m.remoteId && root._byRemoteId[m.remoteId] === id)
            delete root._byRemoteId[m.remoteId];
        delete root.messageByID[id];
    }

    function _trim() {
        const extra = root._idsBuf.length - root.maxLoadedMessages;
        if (extra <= 0)
            return;
        let hist = 0;
        for (const id of root._idsBuf.splice(0, extra)) {
            const m = root.messageByID[id];
            if (m && m._hist)
                hist++;
            root._drop(id);
        }
        if (hist > 0 && root.currentSessionId) {
            root.chatOffset = Math.max(0, root.chatOffset - hist);
            root.hasMoreMessages = true;
        }
    }

    function pushMessage(msg) {
        const id = root._newId();
        msg._id = id;
        root.messageByID[id] = msg;
        root._idsBuf.push(id);
        if (msg.role === "user" || msg.role === "assistant")
            root._liveCount++;
        root._trim();
        root.scheduleIdsFlush();
        return id;
    }

    function addMessage(message, role) {
        if (message.length === 0)
            return;
        root.pushMessage(root.plainMessage({
            "role": role,
            "content": message,
            "rawContent": message,
            "thinking": false,
            "done": true
        }));
    }

    function removeMessage(index) {
        if (index < 0 || index >= root._idsBuf.length)
            return;
        const id = root._idsBuf[index];
        root._idsBuf.splice(index, 1);
        root._drop(id);
        root.scheduleIdsFlush();
    }

    function addToolPart(message, p) {
        const st = p.state || {};
        const entry = {
            tool: p.tool,
            callID: p.callID,
            kind: p.kind || "",
            status: st.status || "pending",
            input: st.input,
            output: st.output ?? ""
        };
        const tools = (message.tools || []).slice();
        const idx = tools.findIndex(t => t.callID === p.callID);
        if (idx >= 0)
            tools[idx] = entry;
        else
            tools.push(entry);
        message.tools = tools;
        root.touchMessage(message);
    }

    function clearMessages() {
        root._chatToken++;
        root._moreToken++;
        root._moreDoneCb = null;
        root._idsBuf = [];
        root.messageByID = ({});
        root._byRemoteId = ({});
        root.messageIDs = [];
        root._idsDirty = false;
        root._liveCount = 0;
        root.hasMoreMessages = false;
        root.loadingMoreMessages = false;
        root.loadingMessages = false;
        root._loadingSession = "";
        root.chatOffset = 0;
        root.liveContent = "";
        root.liveThinkText = "";
        root.liveThinking = false;
        root.liveDone = false;
    }

    function resetView() {
        root.messageQueue = [];
        if (requester.running)
            root.stop();
        root._pendingSend = [];
        root.clearAttachments();
        requester._sessionBusy = false;
        root.clearPermissionFlags();
        root.contextUsage = null;
        root.clearMessages();
        root.autoApproveSession = false;
    }

    function newSession() {
        root.resetView();
        root._patchBackendState({
            sessionId: "",
            tokens: { input: -1, output: -1, total: -1 }
        });
        root.refreshSessions();
    }

    function loadChat(id) {
        if (!id)
            return;
        root.resetView();
        const sid = id.trim().toString();
        root._patchBackendState({ sessionId: sid });
        if (root._bridgeReady)
            root.acpWrite(root.sessionCmd("sync"));
        root.loadMessages(sid);
    }

    function insertBatch(out, prepend) {
        if (!Array.isArray(out) || out.length === 0)
            return 0;
        const map = root.messageByID;
        const batch = new Array(out.length);
        for (let i = 0; i < out.length; i++) {
            const m = out[i];
            const key = root._newId();
            m._id = key;
            m._hist = true;
            if (m.remoteId)
                root._byRemoteId[m.remoteId] = key;
            map[key] = m;
            batch[i] = key;
        }
        root._idsBuf = prepend ? batch.concat(root._idsBuf) : root._idsBuf.concat(batch);
        if (!prepend)
            root._trim();
        root.scheduleIdsFlush();
        return out.length;
    }

    function loadMessages(id) {
        if (!id || !root._bridgeReady)
            return;
        if (root.loadingMessages && root._loadingSession === id)
            return;
        root.loadingMessages = true;
        root._loadingSession = id;
        const tok = ++root._chatToken;
        root.acpWrite({
            cmd: "chat",
            sessionId: id,
            limit: root.chatBatch,
            offset: 0,
            tag: "load:" + tok
        });
    }

    function loadMoreMessages(onDone) {
        if (!root._bridgeReady || root.loadingMoreMessages || root.loadingMessages || !root.hasMoreMessages || !root.currentSessionId) {
            if (onDone)
                onDone();
            return;
        }
        root.loadingMoreMessages = true;
        root._moreSessionAtStart = root.currentSessionId;
        root._moreOffsetAtStart = root.chatOffset;
        root._moreDoneCb = onDone ?? null;
        const tok = ++root._moreToken;
        root.acpWrite({
            cmd: "chat",
            sessionId: root._moreSessionAtStart,
            limit: root.chatBatch,
            offset: root._moreOffsetAtStart + root._liveCount,
            tag: "more:" + tok
        });
    }

    function acpWrite(cmd) {
        if (!bridgeSock.connected) {
            console.warn("harness socket down, dropped:", cmd.cmd);
            root._ensureDaemonAndConnect();
            if (cmd.cmd === "send" || cmd.cmd === "new") {
                root.settleTurn();
                root.addMessage("Error: agent daemon is reconnecting — try again", "interface");
            }
            return false;
        }
        bridgeSock.write(JSON.stringify(cmd) + "\n");
        bridgeSock.flush();
        return true;
    }

    function sessionCmd(cmd, extra) {
        return Object.assign({
            cmd: cmd,
            sessionId: root.currentSessionId,
            cwd: root.sessionCwd(root.currentSessionId)
        }, extra ?? {});
    }

    function settleTurn() {
        requester._sessionBusy = false;
        root._pendingSend = [];
        if (requester.running)
            requester.markDone();
    }

    function _saveModel(modelId) {
        if (typeof modelId !== "string" || modelId.length === 0)
            return;
        root._patchBackendState({ model: modelId });
    }

    function _saveStr(key, value) {
        if (typeof value !== "string" || value.length === 0)
            return;
        const patch = {};
        patch[key] = value;
        root._patchBackendState(patch);
    }

    function adoptModels(list) {
        if (!Array.isArray(list))
            return;
        root.modelList = Array.from(new Set(list));
    }

    function adoptModelNames(map) {
        if (!map || typeof map !== "object")
            return;
        root.modelNames = Object.assign({}, root.modelNames, map);
    }

    function _onChatEvent(event) {
        const tag = String(event.tag ?? "");
        const out = Array.isArray(event.messages) ? event.messages : [];
        if (tag === "load:" + root._chatToken) {
            root.loadingMessages = false;
            if (root._loadingSession !== root.currentSessionId)
                return;
            root.insertBatch(out, false);
            root.chatOffset = out.length;
            root.hasMoreMessages = out.length >= root.chatBatch;
        } else if (tag === "more:" + root._moreToken) {
            root.loadingMoreMessages = false;
            const cb = root._moreDoneCb;
            root._moreDoneCb = null;
            if (root._moreSessionAtStart !== root.currentSessionId) {
                if (cb)
                    cb();
                return;
            }
            const n = root.insertBatch(out, true);
            if (n > 0) {
                root.chatOffset = root._moreOffsetAtStart + n;
                root.hasMoreMessages = out.length >= root.chatBatch;
            } else {
                root.hasMoreMessages = false;
            }
            if (cb)
                cb();
        }
    }

    function handleSSELine(line) {
        if (!line)
            return;
        try {
            root.handleSSE(JSON.parse(line));
        } catch (e) {
            console.warn("handleSSELine parse error:", e, "line:", line);
        }
    }

    function _onSession(event) {
        if (!event.sessionId)
            return;
        const patch = { sessionId: event.sessionId };
        if (typeof event.model === "string" && event.model.length > 0)
            patch.model = event.model;
        if (typeof event.mode === "string" && event.mode.length > 0)
            patch.agent = event.mode;
        if (typeof event.effort === "string" && event.effort.length > 0)
            patch.effort = event.effort;
        root._patchBackendState(patch);
        requester._sessionBusy = false;
        if (requester.running)
            requester.markDone();
        if (Array.isArray(event.efforts))
            root.effortOptions = event.efforts;
        if (Array.isArray(event.modes))
            root.modeOptions = event.modes;
        root.adoptModels(event.models);
        root.adoptModelNames(event.modelNames);
        const pending = root._pendingSend;
        root._pendingSend = [];
        for (const entry of pending)
            root.finishSend(entry.text, entry.attachments);
    }

    function handleSSE(event) {
        if (!event || typeof event.type !== "string")
            return;
        switch (event.type) {
        case "ready":
            root._restartCount = 0;
            root._bridgeReady = true;
            if (event.capabilities && typeof event.capabilities === "object")
                root.capabilities = event.capabilities;
            root.acpWrite(root.currentSessionId ? root.sessionCmd("sync") : { "cmd": "sync" });
            root.acpWrite({ "cmd": "list", "cwd": root.cleanDir("") });
            root.acpWrite({ "cmd": "skills" });
            root.maybePreload();
            return;
        case "sessions":
            if (Array.isArray(event.sessions)) {
                root.sessions = event.sessions.map(s => {
                    const ts = typeof s.updated === "number"
                        ? s.updated
                        : (Number(s.updatedAt) || Date.parse(s.updatedAt) || 0);
                    return {
                        id: s.id ?? s.sessionId ?? "",
                        title: s.title ?? "",
                        directory: s.directory ?? s.cwd ?? "",
                        updated: ts
                    };
                }).filter(s => s.id.length > 0);
            }
            return;
        case "skills":
            if (Array.isArray(event.skills)) {
                root.skills = event.skills.map(s => typeof s === "string"
                    ? ({ name: s, description: "" })
                    : ({ name: String(s?.name ?? ""), description: String(s?.description ?? "") })
                ).filter(s => s.name.length > 0);
            }
            return;
        case "chat":
            root._onChatEvent(event);
            return;
        case "session":
            root._onSession(event);
            return;
        case "efforts":
            if (Array.isArray(event.efforts))
                root.effortOptions = event.efforts;
            root._saveStr("effort", event.effort);
            return;
        case "model":
            root._saveModel(event.model);
            return;
        case "models":
            root.adoptModels(event.models);
            root.adoptModelNames(event.modelNames);
            return;
        case "quota":
            {
                const prev = root.quota ?? ({ tier: "", groups: [] });
                root.quota = {
                    tier: (typeof event.tier === "string" && event.tier.length > 0) ? event.tier : (prev.tier ?? ""),
                    groups: Array.isArray(event.groups) ? event.groups : (prev.groups ?? [])
                };
            }
            return;
        case "usage":
            root._patchBackendState({
                tokens: {
                    input: Number(event.input ?? -1),
                    output: Number(event.output ?? -1),
                    total: Number(event.total ?? -1)
                }
            });
            return;
        case "context":
            root.contextUsage = {
                used: Number(event.used ?? 0),
                size: Number(event.size ?? 0)
            };
            root.turnCost = event.cost ?? null;
            return;
        case "session.info":
            root.refreshSessions();
            return;
        case "mode":
            root._saveStr("agent", event.mode);
            if (Array.isArray(event.modes) && event.modes.length > 0)
                root.modeOptions = event.modes;
            return;
        case "error":
            console.warn("acp bridge error:", event.message);
            root.clearAttachments();
            root.settleTurn();
            root.addMessage("Error: " + (event.message || "unknown bridge error"), "interface");
            return;
        case "agent.exited":
            console.warn("acp agent process exited:", event.message);
            root.settleTurn();
            root.addMessage("Error: agent process died (" + (event.message || "unknown") + ") — reload the shell to respawn it", "interface");
            return;
        case "session.status":
            {
                const s = event.properties && event.properties.status;
                if (s) {
                    requester._sessionBusy = s.type === "busy";
                    if (s.type === "busy" && !requester.running) {
                        // Reconnected to an in-flight turn on the daemon: attach a live bubble.
                        requester.attachLive();
                    } else if (s.type === "idle" && requester.running) {
                        requester.markDone();
                    }
                }
            }
            return;
        case "permission.asked":
            root._onPermissionEvent(event);
            return;
        case "message.updated":
            if (requester.running) {
                const info = event.properties && event.properties.info;
                if (info && info.role === "user")
                    requester._userMessageId = info.id;
            }
            return;
        case "message.part.updated":
            if (requester.running) {
                const part = event.properties && event.properties.part;
                if (part && part.messageID !== requester._userMessageId)
                    requester.processPart(part);
            }
            return;
        case "elicitation":
            root._onElicitation(event);
            return;
        case "compaction":
            root._onCompaction(event);
            return;
        case "child.session":
            root._onChildSession(event);
            return;
        case "steer.result":
            if (event.outcome === "promptRequired")
                NoonUtils.toast({
                    id: 18,
                    header: qsTr("Steer"),
                    content: qsTr("Prompt required"),
                    icon: "info"
                });
            return;
        case "session.forked":
            root.refreshSessions();
            return;
        }
    }

    function _onPermissionEvent(event) {
        const p = event.properties;
        if (!p || !p.tool)
            return;
        if (root._permQueue.some(q => q.reqId === p.id))
            return;

        const title = p.tool.title || "Tool call";
        const mid = root._byRemoteId[p.tool.messageID] ?? requester.messageId;
        if (mid && root.messageByID[mid]) {
            root.updateMessage(mid, m => {
                m.functionPending = true;
                m.permissionID = p.id;
                m.permissionCallID = p.tool.callID;
                m.permissionSessionID = p.sessionID;
            });
            if (!root._permMsgIds.includes(mid))
                root._permMsgIds = root._permMsgIds.concat([mid]);
        }

        const entry = {
            title: title,
            callID: p.tool.callID,
            reqId: p.id,
            sessionID: p.sessionID,
            options: Array.isArray(p.options) ? p.options : []
        };
        root._permQueue = root._permQueue.concat([entry]);

        if (root.autoApproveSession) {
            root.resolvePermission(entry.reqId, true);
            return;
        }
        if (root._permQueue.length === 1) {
            root.pendingPermission = entry;
            root.permissionAsked(title);
        }
    }

    function _clearFlagsFor(callID) {
        const keep = [];
        for (const id of root._permMsgIds) {
            const m = root.messageByID[id];
            if (!m)
                continue;
            if (callID === undefined || m.permissionCallID === callID) {
                root.updateMessage(id, n => {
                    n.functionPending = false;
                    delete n.permissionID;
                    delete n.permissionCallID;
                    delete n.permissionSessionID;
                });
            } else {
                keep.push(id);
            }
        }
        root._permMsgIds = keep;
    }

    function resolvePermission(reqId, approved, optionId) {
        if (reqId === undefined || reqId === "")
            return;
        const reply = {
            cmd: "reply",
            reqId: reqId,
            approved: approved
        };
        if (optionId !== undefined && optionId !== null && optionId !== "")
            reply.optionId = optionId;
        root.acpWrite(reply);
        if (root._permDialog && root._permDialog.reqId === reqId) {
            const dlg = root._permDialog;
            root._permDialog = null;
            Qt.callLater(() => dlg.destroy());
        }
        const entry = root._permQueue.find(e => e.reqId === reqId);
        if (!entry)
            return;
        const wasHead = root.pendingPermission && root.pendingPermission.reqId === reqId;
        root._permQueue = root._permQueue.filter(e => e.reqId !== reqId);
        root._clearFlagsFor(entry.callID);
        if (!wasHead)
            return;
        const head = root._permQueue.length > 0 ? root._permQueue[0] : null;
        root.pendingPermission = head;
        if (!head)
            return;
        if (root.autoApproveSession)
            root.resolvePermission(head.reqId, true);
        else
            root.permissionAsked(head.title);
    }

    function _showPermissionOptions(text, reqId, options) {
        if (root._permDialog) {
            const old = root._permDialog;
            root._permDialog = null;
            Qt.callLater(() => old.destroy());
        }
        const parent = Globals.main.sidebar;
        if (!parent) {
            NoonUtils.requestDialog("assure", {
                title: "Permission Request",
                description: text,
                acceptText: "Accept",
                onAccepted: () => root.resolvePermission(reqId, true),
                onCanceled: () => root.resolvePermission(reqId, false)
            });
            return;
        }
        const buttons = [{
                label: qsTr("Reject"),
                action: () => root.resolvePermission(reqId, false)
            }];
        for (const opt of options) {
            const approved = !String(opt.kind ?? "").startsWith("reject");
            buttons.push({
                label: String(opt.name ?? opt.optionId ?? "Allow"),
                action: () => root.resolvePermission(reqId, approved, opt.optionId)
            });
        }
        root._permDialog = permissionDialogComponent.createObject(parent, {
            reqId: reqId,
            dialogText: text,
            buttonData: buttons
        });
    }

    function respondToPermission(messageData, response) {
        if (!messageData || messageData.permissionID === undefined)
            return;
        root.resolvePermission(messageData.permissionID, response !== "reject");
    }

    function answerPending(approved) {
        const p = root.pendingPermission;
        if (!p)
            return;
        root.resolvePermission(p.reqId, approved);
    }

    function answerAll() {
        root.autoApproveSession = true;
        root.answerPending(true);
        NoonUtils.toast({
            id: 7,
            header: qsTr("Auto-approve on"),
            content: qsTr("All tool calls this session run without asking"),
            icon: "check"
        });
    }

    function clearPermissionFlags(callID) {
        if (callID === undefined) {
            root._permQueue = [];
            root.pendingPermission = null;
            if (root._permDialog) {
                const dlg = root._permDialog;
                root._permDialog = null;
                Qt.callLater(() => dlg.destroy());
            }
        } else {
            root._permQueue = root._permQueue.filter(e => e.callID !== callID);
            root.pendingPermission = root._permQueue.length > 0 ? root._permQueue[0] : null;
        }
        root._clearFlagsFor(callID);
    }

    function approveCommand(messageData) {
        root.respondToPermission(messageData, "once");
    }

    function rejectCommand(messageData) {
        root.respondToPermission(messageData, "reject");
    }

    function _onElicitation(event) {
        if (event.reqId === undefined)
            return;
        const schema = event.schema && typeof event.schema === "object" ? event.schema : {};
        const props = schema.properties && typeof schema.properties === "object"
            ? schema.properties : {};
        const fields = [];
        const values = {};
        for (const key of Object.keys(props)) {
            const spec = props[key] || {};
            let def = spec.default;
            if (def === undefined) {
                if (spec.type === "boolean")
                    def = false;
                else if (spec.type === "array")
                    def = [];
                else if (spec.type === "number" || spec.type === "integer")
                    def = 0;
                else if (NoonUtils.isList(spec.oneOf))
                    def = spec.oneOf[0]?.const ?? "";
                else if (NoonUtils.isList(spec.enum))
                    def = spec.enum[0] ?? "";
                else
                    def = "";
            }
            values[key] = def;
            fields.push({ key: key, spec: spec, values: values });
        }
        root.pendingElicitation = {
            reqId: event.reqId,
            message: String(event.message ?? ""),
            fields: fields,
            values: values
        };
    }

    function answerElicitation(accepted, values) {
        const pending = root.pendingElicitation;
        if (!pending)
            return;
        root.pendingElicitation = null;
        root._writeElicitation(pending.reqId, accepted, values ?? pending.values);
    }

    function _writeElicitation(reqId, accepted, values) {
        const cmd = {
            cmd: "elicit",
            reqId: reqId,
            accepted: accepted
        };
        if (accepted)
            cmd.content = Object.assign({}, values);
        root.acpWrite(cmd);
    }

    function _onCompaction(event) {
        const phase = String(event.phase ?? "start");
        if (phase === root._lastCompactionPhase)
            return;
        root._lastCompactionPhase = phase;
        NoonUtils.toast({
            id: 17,
            header: qsTr("Compaction"),
            content: phase === "start" ? qsTr("Compacting context…") : qsTr("Context compacted"),
            icon: "autorenew"
        });
    }

    function _onChildSession(event) {
        const msg = requester.message;
        if (!msg)
            return;
        root.addToolPart(msg, {
            tool: "child.session",
            callID: String(event.childSessionId ?? ""),
            kind: "child",
            state: {
                status: "info",
                input: {
                    title: String(event.title ?? event.childSessionId ?? "child"),
                    depth: Number(event.depth ?? 0)
                },
                output: ""
            }
        });
    }

    function openInTerm(sessionId = root.currentSessionId) {
        if (!sessionId)
            return;
        if (root.capabilities.openInTerm === false) {
            root.addMessage(`Terminal resume is not supported for ${root.backend}`, "interface");
            return;
        }
        const cmds = {
            opencode: `opencode -s '${sessionId}'`,
            pi: `pi --session '${sessionId}'`,
            hermes: `hermes --resume '${sessionId}'`,
            antigravity: `agy --conversation '${sessionId}'`
        };
        const cmd = cmds[root.backend];
        if (cmd)
            NoonUtils.runInTerminal(cmd);
        else
            root.addMessage(`Terminal resume is not supported for ${root.backend}`, "interface");
    }

    function getModel() {
        return {
            name: root.currentModelId
        };
    }

    function showStatus() {
        const tc = root.tokenCount;
        const cu = root.contextUsage;
        const fmt = n => Number(n ?? 0).toLocaleString();
        const tokens = (tc && tc.total >= 0) ? (fmt(tc.total) + " total (" + fmt(tc.input) + " in / " + fmt(tc.output) + " out)") : "(none yet)";
        const ctx = (cu && cu.size > 0) ? (fmt(cu.used) + " / " + fmt(cu.size) + " (" + Math.round(100 * cu.used / cu.size) + "%)") : "(unknown)";
        const modelLabel = root.currentModelName && root.currentModelName !== root.currentModelId
            ? (root.currentModelName + " (" + root.currentModelId + ")")
            : (root.currentModelId || "(none)");
        const lines = [
            "Backend: " + root.backend + (root.quota?.tier ? (" · " + root.quota.tier) : ""),
            "Session: " + (root.currentSessionId || "(none)"),
            "Model: " + modelLabel,
            "Effort: " + (root.currentEffortId || "(none)"),
            "Agent mode: " + root.currentAgentId,
            "Auto-approve: " + (root.autoApproveSession ? "on (this session)" : "off"),
            "Last turn tokens: " + tokens,
            "Context window: " + ctx
        ];
        if (root.turnCost && root.turnCost.amount != null)
            lines.push("Session cost: $" + Number(root.turnCost.amount).toFixed(4) + (root.turnCost.currency ? (" " + root.turnCost.currency) : ""));
        if (root.activeQuotaBucket) {
            const q = root.activeQuotaBucket;
            lines.push("Quota (" + q.groupName + "): " + q.percent + "%" + (q.resetShort ? (" (resets in " + q.resetShort + ")") : ""));
        }
        const text = lines.join("\n");
        root.pushMessage(root.plainMessage({
            role: "interface",
            content: text,
            rawContent: text,
            thinking: false,
            done: true,
            widgetType: "status"
        }));
    }

    function setModel(modelId) {
        if (!modelId || modelId.length === 0)
            return;
        root._saveModel(modelId);
        if (root.currentSessionId)
            root.acpWrite(root.sessionCmd("model", {
                model: modelId
            }));
        root.addMessage("Model set to " + modelId, "interface");
    }

    function setEffort(effort) {
        if (root.capabilities.effort === false) {
            root.addMessage(`Effort is not supported by ${root.backend}`, "interface");
            return;
        }
        const e = (effort ?? "").trim();
        if (!e) {
            root._patchBackendState({ effort: "" });
            root.addMessage("Effort cleared", "interface");
            return;
        }
        if (root.effortOptions.length > 0 && !root.effortOptions.includes(e)) {
            root.addMessage("Effort '" + e + "' not offered by server (offers: " + root.effortOptions.join(", ") + ")", "interface");
            return;
        }
        root._patchBackendState({ effort: e });
        if (root.currentSessionId)
            root.acpWrite(root.sessionCmd("effort", {
                effort: e
            }));
        if (root.effortOptions.length === 0)
            root.addMessage("Effort set to " + e + " (server offers no effort levels for the current model — stored, applies when available)", "interface");
        else
            root.addMessage("Effort set to " + e, "interface");
    }

    function setAgent(mode) {
        if (root.capabilities.mode === false) {
            root.addMessage(`Agent modes are not supported by ${root.backend}`, "interface");
            return;
        }
        const m = (mode ?? "").trim();
        if (!m)
            return;
        const valid = root.modeOptions.length > 0 ? root.modeOptions : root.modeFallback;
        if (!valid.includes(m)) {
            root.addMessage("Unknown agent mode '" + m + "' (known: " + valid.join(", ") + ")", "interface");
            return;
        }
        root._patchBackendState({ agent: m });
        if (root.currentSessionId)
            root.acpWrite(root.sessionCmd("mode", {
                mode: m
            }));
        root.addMessage("Agent mode set to " + m + " (server confirms on next event)", "interface");
    }

    function cleanDir(dir) {
        const clean = Paths.methods.trim(String(dir ?? ""));
        if (!clean.startsWith("/") || clean.includes("file:"))
            return Paths.methods.trim(Paths.standard.home);
        return clean;
    }

    function _rebuildCwdMap() {
        const map = ({});
        for (const s of root.sessions) {
            if (s && s.id && s.directory)
                map[s.id] = root.cleanDir(s.directory);
        }
        root._cwdBySession = map;
    }

    function sessionCwd(sessionId) {
        return root._cwdBySession[sessionId] ?? root.cleanDir("");
    }

    function refreshSessions() {
        if (!root._bridgeReady || root._sessDirty)
            return;
        root._sessDirty = true;
        NoonUtils.inlineTimer(() => {
            root._sessDirty = false;
            if (root._bridgeReady)
                root.acpWrite({ "cmd": "list", "cwd": root.cleanDir("") });
        }, 100);
    }

    function createSessionAndSend(message) {
        const attachments = root._pendingAttachments.slice();
        root.clearAttachments();
        requester._sessionBusy = true;
        root._pendingSend = [...root._pendingSend, { text: message, attachments: attachments }];
        root.acpWrite(root.sessionCmd("new", {
            model: root.currentModelId,
            effort: root.effortOptions.includes(root.currentEffortId) ? root.currentEffortId : "",
            mode: root.currentAgentId
        }));
    }

    function sendUserMessage(message) {
        if (message.length === 0 && root._pendingAttachments.length === 0)
            return;
        if (requester._sessionBusy || !root.currentSessionId)
            root.createSessionAndSend(message);
        else
            root.finishSend(message);
    }

    function finishSend(message, attachments) {
        const atts = attachments ?? root._pendingAttachments.slice();
        root.clearAttachments();
        const id = root.pushMessage(root.plainMessage({
            "role": "user",
            "content": message,
            "rawContent": message,
            "thinking": false,
            "done": true,
            "queued": true,
            "attachments": atts
        }));
        root.queueMessage(id, message, atts);
    }

    function queueMessage(id, text, attachments) {
        root.messageQueue = [...root.messageQueue,
            {
                id: id,
                text: text,
                attachments: attachments ?? []
            }
        ];
        if (!requester.running)
            root.processQueue();
    }

    function processQueue() {
        if (requester.running)
            return;
        while (root.messageQueue.length > 0) {
            const next = root.messageQueue[0];
            root.messageQueue = root.messageQueue.slice(1);
            if (!root.messageByID[next.id])
                continue;
            root.updateMessage(next.id, m => {
                m.queued = false;
            });
            requester.makeRequest(next.text, next.attachments);
            return;
        }
    }

    function finalizeResponse() {
        root.refreshSessions();
        root.responseFinished();
        root.processQueue();
    }

    function regenerate(messageIndex) {
        const buf = root._idsBuf;
        if (messageIndex < 0 || messageIndex >= buf.length)
            return;
        const message = root.messageByID[buf[messageIndex]];
        if (!message || message.role !== "assistant")
            return;
        for (const id of buf.splice(messageIndex, buf.length - messageIndex))
            root._drop(id);
        root.scheduleIdsFlush();

        let lastUserID = "";
        for (let i = buf.length - 1; i >= 0; i--) {
            const m = root.messageByID[buf[i]];
            if (m && m.role === "user") {
                lastUserID = buf[i];
                break;
            }
        }
        if (!lastUserID)
            return;
        root.messageQueue = [
            {
                id: lastUserID,
                text: root.messageByID[lastUserID].rawContent,
                attachments: root.messageByID[lastUserID].attachments ?? []
            },
            ...root.messageQueue];
        if (!requester.running)
            root.processQueue();
    }

    function stop() {
        if (!requester.running)
            return;
        requester.running = false;
        root.acpWrite({
            cmd: "cancel",
            sessionId: root.currentSessionId
        });
        root.clearPermissionFlags();
        const mark = "\n\n*[Stopped]*";
        const apply = m => {
            m.thinking = false;
            m.done = true;
            m.rawContent += mark;
            m.content += mark;
        };
        if (requester.message) {
            if (!root.updateMessage(requester.messageId, apply))
                apply(requester.message);
            requester.syncLive();
        }
        root.finalizeResponse();
    }

    function addAnnotations(urls) {
        const list = Array.isArray(urls) ? urls : [urls];
        const valid = list.map(u => {
            const s = String(u ?? "").trim();
            if (!s)
                return "";
            return s.startsWith("file://") ? s : "file://" + s;
        }).filter(u => u.length > 7 && !root._pendingAnnotations.includes(u));

        if (valid.length > 0) {
            root._pendingAnnotations = root._pendingAnnotations.concat(valid);
            return true;
        }
        return false;
    }

    function removeAnnotation(uri) {
        root._pendingAnnotations = root._pendingAnnotations.filter(i => i !== uri);
    }

    function clearAnnotations() {
        root._pendingAnnotations = [];
    }

    function pickAttachments() {
        DBusService.pickFiles({
            title: qsTr("Attach files"),
            multiple: true
        }, uris => {
            for (const f of uris)
                root.addAttachment(f);
        });
    }

    function addAttachment(path) {
        let p = String(path ?? "");
        if (p.startsWith("file://")) {
            p = p.slice(7);
            try {
                p = decodeURIComponent(p);
            } catch (e) {
                // Leave malformed encoding untouched.
            }
        }
        if (p && !root._pendingAttachments.includes(p))
            root._pendingAttachments = root._pendingAttachments.concat([p]);
    }

    function removeAttachment(path) {
        root._pendingAttachments = root._pendingAttachments.filter(p => p !== path);
    }

    function clearAttachments() {
        root._pendingAttachments = [];
    }

    function captureWindowAnnotation() {
        root._waitingForScreenshot = true;
        ScreenShotService.request({
            region: ScreenShotService.Regions.Window,
            temp: true
        });
    }

    Connections {
        target: ScreenShotService
        function onScreenshotCompleted(path) {
            if (!root._waitingForScreenshot)
                return;
            root._waitingForScreenshot = false;
            root.addAnnotations(path);

            if (!Globals.main.sidebar.reveal || Globals.main.sidebar.selectedCategory !== "AI")
                Ipc.call(["sidebar", "reveal", "AI"]);
        }
        function onScreenshotCancelled() {
            root._waitingForScreenshot = false;
        }
    }

    Component {
        id: permissionDialogComponent
        CenterDialog {
            id: permDlg
            property var reqId: ""
            property string dialogText: ""

            show: true
            onDismissed: root.resolvePermission(permDlg.reqId, false)

            contentItem: Item {
                implicitWidth: 400
                implicitHeight: msg.implicitHeight

                StyledText {
                    id: msg
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    text: permDlg.dialogText
                    wrapMode: Text.WordWrap
                    color: Colors.colOnLayer0
                    font: Fonts.request("main", "small")
                }
            }
        }
    }

    Process {
        id: mcpProc
        running: true
        command: ["python3", Paths.shellDir + "/scripts/noon_mcp.py"]
        onExited: {
            if (root._restartingMcp) {
                root._restartingMcp = false;
                mcpProc.running = true;
            }
        }
    }

    // Single reconnect loop: while disconnected, retry the socket every tick and
    // (re)spawn the daemon every few ticks. The daemon's flock makes extra spawns no-ops.
    Timer {
        id: reconnectTimer
        interval: 400
        repeat: true
        running: !bridgeSock.connected
        onTriggered: {
            if (root._restartCount % 5 === 0)
                root._spawnDaemon();
            root._restartCount++;
            bridgeSock.connected = false;
            bridgeSock.connected = true;
        }
    }

    Socket {
        id: bridgeSock
        path: root.socketPath
        connected: true
        parser: SplitParser {
            splitMarker: "\n"
            onRead: data => root.handleSSELine(data)
        }
        onConnectionStateChanged: {
            if (bridgeSock.connected) {
                root._restartCount = 0;
                root.acpWrite({ cmd: "backend", backend: root.backend });
            } else {
                // Daemon gone (crash/kill): any in-flight turn died with it.
                root._bridgeReady = false;
                root.settleTurn();
            }
        }
    }

    QtObject {
        id: requester
        property var message: null
        property string messageId: ""
        property bool running: false
        property string _userMessageId: ""
        property bool _sessionBusy: false
        property bool _liveDirty: false

        function syncLive() {
            const m = requester.message;
            if (!m)
                return;
            root.liveContent = m.content;
            root.liveThinkText = m.thinkText;
            root.liveThinking = m.thinking;
            root.liveDone = m.done;
            requester._liveDirty = false;
        }

        function markLiveDirty() {
            if (!requester._liveDirty) {
                requester._liveDirty = true;
                NoonUtils.inlineTimer(requester.syncLive, 50);
            }
        }

        function processPart(p) {
            const msg = requester.message;
            if (!msg)
                return;
            if (!msg.remoteId && p.messageID) {
                msg.remoteId = p.messageID;
                if (requester.messageId)
                    root._byRemoteId[p.messageID] = requester.messageId;
            }
            if (p.type === "reasoning" && p.text) {
                msg.thinking = false;
                msg.thinkText += p.text;
            } else if (p.type === "text" && p.text) {
                msg.thinking = false;
                msg.content += p.text;
                msg.rawContent += p.text;
            } else if (p.type === "tool") {
                msg.thinking = false;
                root.addToolPart(msg, p);
                return;
            }
            requester.markLiveDirty();
        }

        function attachLive() {
            requester.running = true;
            requester._userMessageId = "";
            requester.message = root.plainMessage({
                "role": "assistant",
                "content": "",
                "rawContent": "",
                "thinking": true,
                "done": false
            });
            requester.messageId = "";
            requester.syncLive();
            requester.messageId = root.pushMessage(requester.message);
        }

        function makeRequest(userMessage, attachments) {
            const atts = Array.isArray(attachments) ? attachments : [];
            requester.attachLive();

            root.acpWrite(root.sessionCmd("send", {
                text: userMessage,
                model: root.currentModelId,
                effort: root.effortOptions.includes(root.currentEffortId) ? root.currentEffortId : "",
                mode: root.currentAgentId,
                attachments: atts
            }));
        }

        function markDone() {
            const msg = requester.message;
            if (!msg || msg.done)
                return;
            requester.running = false;
            const apply = m => {
                m.done = true;
                m.thinking = false;
            };
            if (!root.updateMessage(requester.messageId, apply))
                apply(msg);
            requester.syncLive();
            root.finalizeResponse();
        }
    }
}

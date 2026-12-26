import QtQuick
import Quickshell
import qs.services
import qs.common
import qs.common.functions

/*
    All AiChat logic lives here. AiChat.qml only declares UI structure,
    the command registry, and one-line delegations.
    Wiring (set by AiChat on creation): inputField, suggestionsView,
    scrollView, commands, commandPrefix.
*/

QtObject {
    id: root

    signal expandRequested

    property var inputField
    property var suggestionsView
    property var scrollView
    property var commands: []
    property string commandPrefix: "/"
    property var suggestionList: []
    property string suggestionMode: ""
    property bool _suppressSuggestions: false

    readonly property var argHandlers: ({
            "backend": handleBackendSuggestions,
            "model": handleModelSuggestions,
            "effort": handleEffortSuggestions,
            "agent": handleAgentSuggestions,
            "session": handleSessionsSuggestions,
            "voice": handleVoiceSuggestions,
            "tts_provider": handleTtsProviderSuggestions,
            "speed": handleSpeedSuggestions
        })

    function activeMentionToken() {
        const text = inputField?.text ?? "";
        const cursor = inputField?.cursorPosition ?? text.length;
        const before = text.slice(0, cursor);
        const match = /(?:^|[\s(\[{,;:"'])@([A-Za-z0-9_.-]*)$/.exec(before);
        if (!match)
            return null;
        const query = match[1];
        const atStart = cursor - query.length - 1;
        return {
            start: atStart,
            end: cursor,
            query: query
        };
    }

    function inputQuery() {
        return (inputField?.text ?? "").split(" ")[1] ?? "";
    }

    function inputIsFirstWord() {
        return (inputField?.text ?? "").trim().split(" ").length === 1;
    }

    function sendText(text) {
        if ((text ?? "").trim().length === 0 && Harness._pendingAttachments.length === 0)
            return;
        const parts = text.trim().split(" ");
        const cmd = commands.find(c => c.name === parts[0].substring(1));
        text.startsWith(commandPrefix) && cmd ? cmd.execute(parts.slice(1)) : Harness.sendUserMessage(text);
        scrollView?.positionViewAtEnd();
    }

    function updateSuggestions() {
        if (_suppressSuggestions)
            return;
        if (suggestionsView) {
            suggestionsView.selectedIndex = 0;
            suggestionsView.pageOffset = 0;
        }
        const raw = inputField?.text ?? "";
        const trimmed = raw.trim();

        if (!trimmed.startsWith(commandPrefix)) {
            const mention = activeMentionToken();
            if (mention) {
                suggestionMode = "skill";
                handleSkillsSuggestions(mention.query);
                return;
            }
            suggestionMode = "";
            suggestionList = [];
            return;
        }

        suggestionMode = "command";
        const words = trimmed.split(" ");
        const commandWord = words[0].substring(1);
        const hasArg = words.length > 1;

        if (hasArg) {
            const handler = argHandlers[commandWord];
            handler ? handler() : (suggestionList = []);
        } else {
            const isExact = commands.some(c => c.name === commandWord);
            isExact && argHandlers[commandWord] ? argHandlers[commandWord]() : handleCommandSuggestions(commandWord);
        }
    }

    function acceptSuggestion(word) {
        if (!inputField)
            return null;
        if (suggestionMode === "skill") {
            const mention = activeMentionToken();
            const text = inputField.text;
            _suppressSuggestions = true;
            if (mention) {
                const hasSpaceAfter = text.charAt(mention.end) === " ";
                const insert = hasSpaceAfter ? word : (word + " ");
                const next = text.slice(0, mention.start) + insert + text.slice(mention.end);
                const nextPos = mention.start + word.length + 1;
                inputField.text = next;
                inputField.cursorPosition = Math.min(nextPos, next.length);
            } else {
                inputField.text = text + word + " ";
                inputField.cursorPosition = inputField.text.length;
            }
            _suppressSuggestions = false;
            suggestionMode = "";
            suggestionList = [];
            inputField.forceActiveFocus();
            return inputField.text;
        }
        const words = inputField.text.trim().split(/\s+/);
        words[words.length - 1] = word;
        inputField.text = words.join(" ") + " ";
        inputField.cursorPosition = inputField.text.length;
        inputField.forceActiveFocus();
        return inputField.text;
    }

    function moveSelection(delta) {
        const view = suggestionsView;
        if (!view)
            return;
        const len = suggestionList.length;
        if (len === 0) {
            view.selectedIndex = 0;
            return;
        }
        const next = view.selectedIndex + delta;
        if (next < 0 || next >= len)
            return;
        view.selectedIndex = next;
        view.pageOffset = Math.max(0, Math.min(Math.floor(next / view.pageSize) * view.pageSize, len - view.pageSize));
    }

    function acceptSelectedWord() {
        const view = suggestionsView;
        if (view && view.selectedIndex >= 0 && view.selectedIndex < suggestionList.length)
            return acceptSuggestion(suggestionList[view.selectedIndex].name);
        return null;
    }

    function handleInputKeyPress(event) {
        const view = suggestionsView;
        switch (event.key) {
        case Qt.Key_Tab:
            acceptSelectedWord();
            event.accepted = true;
            break;
        case Qt.Key_Up:
            if (view?.visible) {
                moveSelection(-1);
                event.accepted = true;
            }
            break;
        case Qt.Key_Down:
            if (view?.visible) {
                moveSelection(1);
                event.accepted = true;
            }
            break;
        case Qt.Key_Escape:
            if (view?.visible) {
                suggestionMode = "";
                suggestionList = [];
                event.accepted = true;
            }
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            // Empty input + pending approval: Enter approves,
            // Ctrl+Enter approves all for the session.
            if ((inputField?.text ?? "").trim().length === 0 && Harness.pendingPermission) {
                if (event.modifiers & Qt.ControlModifier)
                    Harness.answerAll();
                else
                    Harness.answerPending(true);
                event.accepted = true;
                break;
            }
            if (event.modifiers & Qt.ShiftModifier) {
                inputField?.insert(inputField.cursorPosition, "\n");
            } else if (view?.visible && view.selectedIndex !== -1 && suggestionMode === "skill") {
                acceptSelectedWord();
            } else {
                let text = inputField?.text ?? "";
                if (view?.visible && view.selectedIndex !== -1)
                    text = acceptSelectedWord();
                inputField?.clear();
                sendText(text);
            }
            event.accepted = true;
            break;
        default:
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_O) {
                Ipc.call(["sidebar", "toggle_expand"]);
                event.accepted = true;
                return;
            }

            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
                Ipc.call(["sidebar", "toggle_pin"]);
                event.accepted = true;
                return;
            }
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) {
                if (event.modifiers & Qt.ShiftModifier) {
                    if (inputField)
                        inputField.text += Quickshell.clipboardText;
                    event.accepted = true;
                    return;
                }
                const paths = clipboardFilePaths();
                if (paths.length > 0 && inputField) {
                    inputField.insert(inputField.cursorPosition, paths.join(" "));
                    event.accepted = true;
                }
            }
        }
    }

    function handleGlobalKey(event) {
        inputField?.forceActiveFocus();
        if (event.modifiers & Qt.ControlModifier) {
            switch (event.key) {
            case Qt.Key_L:
                Harness.clearMessages();
                break;
            case Qt.Key_R:
                Harness.regenerate(Harness.messageIDs.length - 1);
                break;
            case Qt.Key_O:
                root.expandRequested();
                break;
            }
            event.accepted = true;
        }
    }

    function notifyPermissionAsked(title) {
        scrollView?.positionViewAtEnd();
        NoonUtils.toast({
            header: qsTr("AI needs approval"),
            content: title,
            icon: "key"
        });
    }

    function handleCommandSuggestions(query) {
        suggestionList = commandSuggestions(commands, query, commandPrefix);
    }

    function handleBackendSuggestions() {
        const entries = Harness.availableBackends.map(b => ({
                    value: b,
                    icon: Harness.backendIcon(b),
                    description: b === Harness.backend ? qsTr("Active backend") : qsTr("Switch backend to %1").arg(b)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "backend", inputIsFirstWord());
    }

    function handleModelSuggestions() {
        const entries = Harness.modelList.map(m => {
            const label = Harness.modelDisplayName(m);
            return {
                value: m,
                display: label || m,
                matchText: label && label !== m ? (label + " " + m) : m,
                icon: Harness.modelIcon(m),
                description: qsTr("Set model to %1").arg(m)
            };
        });
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "model", inputIsFirstWord(), e => e.matchText);
    }

    function handleEffortSuggestions() {
        if (Harness.capabilities.effort === false) {
            suggestionList = [];
            return;
        }
        const list = Harness.effortOptions.length > 0 ? Harness.effortOptions : Harness.effortList;
        const entries = list.map(m => ({
                    value: m,
                    description: qsTr("Set effort to %1").arg(m)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "effort", inputIsFirstWord());
    }

    function handleSkillsSuggestions(query) {
        const q = query ?? "";
        const entries = Harness.skills.map(s => {
            const name = typeof s === "string" ? s : String(s?.name ?? "");
            const desc = typeof s === "string" ? "" : String(s?.description ?? "");
            return {
                name: "@" + name,
                displayName: "@" + name,
                matchText: name,
                materialIcon: "auto_awesome",
                description: desc || qsTr("Inject %1 skill").arg(name)
            };
        }).filter(e => e.matchText.length > 0);
        suggestionList = fuzzyEntries(entries, q, e => e.matchText);
    }

    function handleAgentSuggestions() {
        if (Harness.capabilities.mode === false) {
            suggestionList = [];
            return;
        }
        const list = Harness.modeOptions.length > 0 ? Harness.modeOptions : Harness.modeFallback;
        const entries = list.map(m => ({
                    value: m,
                    description: qsTr("Set agent mode to %1").arg(m)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "agent", inputIsFirstWord());
    }

    function handleSessionsSuggestions() {
        const entries = Harness.sessions.map(s => ({
                    value: s.id,
                    display: s.title,
                    matchText: s.title,
                    description: qsTr("Session from %1").arg(friendlySessionTime(s.updated))
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "session", inputIsFirstWord(), e => e.matchText);
    }

    function handleVoiceSuggestions() {
        const pid = VoiceService.liveProvider || VoiceService.ttsProvider || "edge_tts";
        const entry = VoiceService.ttsProviders.find(p => p && p.id === pid);
        const voices = Array.isArray(entry?.voices) ? entry.voices : [];
        const entries = voices.map(v => ({
                    value: v,
                    description: v === VoiceService.liveVoice ? qsTr("Active voice (%1)").arg(pid) : qsTr("Set voice to %1").arg(v)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "voice", inputIsFirstWord());
    }

    function handleTtsProviderSuggestions() {
        const current = VoiceService.liveProvider || "auto";
        const entries = VoiceService.availableTtsProviders.map(p => ({
                    value: p,
                    description: p === current ? qsTr("Active TTS provider") : qsTr("Switch TTS provider to %1").arg(p)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "tts_provider", inputIsFirstWord());
    }

    function handleSpeedSuggestions() {
        const presets = ["0.8", "0.9", "1.0", "1.1", "1.25", "1.5"];
        const entries = presets.map(s => ({
                    value: s,
                    description: qsTr("Set speech speed to %1x").arg(s)
                }));
        suggestionList = argSuggestions(entries, inputQuery(), commandPrefix, "speed", inputIsFirstWord());
    }

    function fuzzyEntries(entries, query, nameFn) {
        if (query.length === 0)
            return entries.slice();
        const source = entries.map(e => ({
                    name: nameFn(e),
                    prepared: Fuzzy.prepare(nameFn(e)),
                    obj: e
                }));
        return Fuzzy.go(query, source, {
            all: true,
            key: "name"
        }).map(r => r.obj?.obj ?? r.obj);
    }

    function commandSuggestions(commands, query, prefix) {
        return fuzzyEntries(commands, query, c => c.name).map(cmd => ({
                    name: prefix + cmd.name,
                    displayName: prefix + cmd.name,
                    description: cmd.description ?? ""
                }));
    }

    function argSuggestions(entries, query, prefix, cmdName, isFirst, nameFn) {
        return fuzzyEntries(entries, query, nameFn ?? (e => e.value)).map(entry => ({
                    name: (isFirst ? prefix + cmdName + " " : "") + entry.value,
                    displayName: entry.display ?? entry.value,
                    description: entry.description ?? "",
                    icon: entry.icon ?? ""
                }));
    }

    function friendlySessionTime(ts) {
        const secs = Math.max(0, Math.floor((new Date() - new Date(ts)) / 1000));
        if (secs < 60)
            return "just now";
        const mins = Math.floor(secs / 60);
        if (mins < 60)
            return mins + " min ago";
        const hours = Math.floor(mins / 60);
        if (hours < 24)
            return hours + " h ago";
        const days = Math.floor(hours / 24);
        if (days < 7)
            return days + " d ago";
        return Qt.formatDateTime(new Date(ts), "MMM d, yyyy");
    }

    // File managers copy files as a text/uri-list
    // ("file:///a\nfile:///b"). Detect that shape so plain Ctrl+V drops
    // local paths instead of raw URIs; otherwise returns [] and the field
    // keeps its default paste behavior.
    function clipboardFilePaths() {
        const lines = (Quickshell.clipboardText || "").split("\n").map(l => l.trim()).filter(l => l.length > 0);
        if (lines.length === 0 || !lines.every(l => l.startsWith("file://")))
            return [];
        return lines.map(l => {
            let p;
            try {
                p = decodeURIComponent(l.replace(/^file:\/\//, ""));
            } catch (e) {
                p = l.replace(/^file:\/\//, "");
            }
            return p.includes(" ") ? `"${p}"` : p;
        });
    }
}

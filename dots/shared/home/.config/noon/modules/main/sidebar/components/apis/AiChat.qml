import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.qmlmodels
import Quickshell
import qs.services
import qs.common
import qs.common.widgets
import qs.common.functions
import "aiChat"

SidebarItemContainer {
    id: root

    property real padding: Padding.huge
    property alias focusItem: messageInputField
    property var inputField: messageInputField
    property string commandPrefix: "/"
    property bool isRecording: VoiceService.recording || VoiceService.liveActive

    readonly property var allCommands: [
        {
            name: "new",
            description: qsTr("Start New Session"),
            execute: args => Harness.newSession()
        },
        {
            name: "live",
            description: qsTr("Toggle full-stage live voice session"),
            execute: () => VoiceService.toggleLive({
                freshSession: false
            })
        },
        {
            name: "voice",
            description: qsTr("List or set voice for live/TTS (e.g. /voice en-US-EmmaNeural)"),
            execute: args => {
                const name = args.join(" ").trim();
                const entry = root._activeTtsEntry();
                const pid = entry?.id || VoiceService.liveProvider || "edge_tts";
                const voices = Array.isArray(entry?.voices) ? entry.voices : [];
                if (!name) {
                    const list = voices.length > 0 ? voices.join(", ") : "(provider default)";
                    Harness.addMessage(`Voice (${pid}): ${VoiceService.liveVoice || "default"} — available: ${list}`, "interface");
                    return;
                }
                Mem.options.services.liveVoice.voice = name;
                Mem.options.services.tts.voice = name;
                Harness.addMessage(`Voice set to: ${name}`, "interface");
            }
        },
        {
            name: "tts_provider",
            description: qsTr("List or switch TTS provider (edge_tts/groq/google_gemini/...)"),
            execute: args => {
                const id = args.join(" ").trim();
                const ready = VoiceService.ttsProviders.filter(p => p && p.enabled && p.adapter_supported).map(p => p.id);
                if (!id) {
                    Harness.addMessage(`TTS provider: ${VoiceService.liveProvider || "auto"} — available: ${ready.join(", ")}`, "interface");
                    return;
                }
                const next = id === "auto" ? "" : id;
                Mem.options.services.liveVoice.provider = next;
                Mem.options.services.tts.provider = next;
                const entry = next ? VoiceService.ttsProviders.find(p => p && p.id === next) : null;
                const nextVoice = entry?.default_voice || "";
                Mem.options.services.liveVoice.voice = nextVoice;
                Mem.options.services.tts.voice = nextVoice;
                Harness.addMessage(`TTS provider set to: ${id}`, "interface");
            }
        },
        {
            name: "speed",
            description: qsTr("Show or set TTS speech speed (0.5 - 2.0)"),
            execute: args => {
                const raw = args[0];
                if (!raw) {
                    Harness.addMessage(`Voice speed: ${VoiceService.liveSpeed.toFixed(2)}x`, "interface");
                    return;
                }
                const val = Number(raw);
                if (isNaN(val) || val < 0.5 || val > 2.0) {
                    Harness.addMessage("Speed must be a number between 0.5 and 2.0", "interface");
                    return;
                }
                Mem.options.services.liveVoice.speed = val;
                Mem.options.services.tts.speed = val;
                Harness.addMessage(`Voice speed set to: ${val.toFixed(2)}x`, "interface");
            }
        },
        {
            name: "stop_voice",
            description: qsTr("Stop active live session and TTS playback"),
            execute: () => {
                VoiceService.stopLive();
                VoiceService.stopSpeaking();
            }
        },
        {
            name: "wake",
            description: qsTr("Toggle hands-free wake word (Hey Noon / OK Noon)"),
            execute: args => {
                const arg = (args[0] ?? "").trim().toLowerCase();
                if (arg === "on" || arg === "enable")
                    WakeWordService.setEnabled(true);
                else if (arg === "off" || arg === "disable")
                    WakeWordService.setEnabled(false);
                else if (arg === "status") {
                    const phrases = WakeWordService.phrases.join(", ");
                    Harness.addMessage(`Wake word: ${WakeWordService.enabled ? "on" : "off"} (${WakeWordService.listening ? "listening" : "paused"}) — phrases: ${phrases}`, "interface");
                    return;
                } else
                    WakeWordService.toggle();
                Harness.addMessage(`Wake word ${WakeWordService.enabled ? "enabled" : "disabled"} (${WakeWordService.phrases.join(", ")})`, "interface");
            }
        },
        {
            name: "compact",
            description: qsTr("Compact session context"),
            execute: () => Harness.sendUserMessage("/compact")
        },
        {
            name: "session",
            description: qsTr("Select Session"),
            execute: args => Harness.loadChat(args.join(" ").trim())
        },
        {
            name: "scale",
            description: qsTr("Change response's font scale by decimal."),
            execute: args => Mem.options.services.harness.fontScale = Number(args.join(" ").trim()) || 1.0
        },
        {
            name: "backend",
            description: qsTr("Switch AI backend (%1)").arg(Harness.availableBackends.join("/")),
            execute: args => {
                const name = args.join(" ").trim();
                if (!name) {
                    Harness.addMessage(`Backend: ${Harness.backend} (available: ${Harness.availableBackends.join(", ")})`, "interface");
                    return;
                }
                Harness.switchBackend(name);
            }
        },
        {
            name: "model",
            description: qsTr("Choose model"),
            execute: args => Harness.setModel(args[0])
        },
        {
            name: "effort",
            description: qsTr("Choose effort"),
            execute: args => Harness.setEffort(args[0])
        },
        {
            name: "agent",
            description: qsTr("Choose agent mode (plan/build)"),
            execute: args => Harness.setAgent(args[0])
        },
        {
            name: "reload",
            description: qsTr("Force reload sessions, models, skills, and clear stale state"),
            execute: () => Harness.reload()
        },
        {
            name: "stats",
            description: qsTr("Show provider, session, and token stats"),
            execute: () => Harness.showStatus()
        },
        {
            name: "clear",
            description: qsTr("Clear visible messages (agent memory kept, use /new for fresh)"),
            execute: () => Harness.clearMessages()
        },
        {
            name: "more",
            description: qsTr("Load older messages"),
            execute: () => Harness.loadMoreMessages()
        },
        {
            name: "test",
            description: qsTr("Test Markdown and LaTeX rendering"),
            execute: () => {
                Harness.clearMessages();
                const tests = [
                    "# Heading 1\n## Heading 2\n### Heading 3\n#### Heading 4",
                    "Formatting: **bold**, *italic*, ***bold italic***, __underline bold__, ~~strike~~, `inline_code`, and a [link](https://example.com).",
                    "Unordered:\n- First item with **bold**\n- Second item with `code_var`\n- Third item with $$E = mc^2$$\n\nOrdered:\n1. Step one\n2. Step two\n3. Step three",
                    "> Simple blockquote line\n> Second line with **bold** and $$x = \\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}$$\n\n---\n\nText after horizontal rule.",
                    "| Name | Formula | Status |\n| --- | --- | --- |\n| Energy | $$E = mc^2$$ | **ok** |\n| Trig | $$\\sin^2 \\theta + \\cos^2 \\theta = 1$$ | `verified` |\n| Limit | $$\\lim_{x \\to 0} \\frac{\\sin x}{x} = 1$$ | *done* |",
                    "Code fence test:\n```qml\nTextEdit {\n    textFormat: TextEdit.RichText\n    color: Colors.colOnLayer1\n}\n```",
                    "HTML escape test: `a < b && c > d` and plain x < y > z & w",
                    "Inline: $$E = mc^2$$",
                    "Quadratic: $$x = \\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}$$",
                    "Integral: $$\\int_{a}^{b} f(x)\\,dx = F(b) - F(a)$$",
                    "Matrix: $$\\begin{pmatrix} a & b \\\\ c & d \\end{pmatrix}$$",
                    "Summation: $$\\sum_{k=1}^{n} \\frac{1}{k} \\approx \\ln(n) + \\gamma$$",
                    "Greek: $$\\alpha \\beta \\gamma \\delta \\epsilon \\theta \\pi \\sigma \\omega \\phi \\psi \\mu$$",
                    "Limit: $$\\lim_{x \\to 0} \\frac{\\sin x}{x} = 1$$",
                    "Trig: $$\\sin^2 \\theta + \\cos^2 \\theta = 1$$",
                    "Nested fraction: $$\\frac{1 + \\frac{1}{x}}{1 - \\frac{1}{x}}$$",
                    "Piecewise: $$f(x) = \\begin{cases} x^2 & x \\ge 0 \\\\ -x & x < 0 \\end{cases}$$",
                    "Decorations: $$\\hat{a} \\; \\bar{b} \\; \\vec{c} \\; \\dot{d} \\; \\ddot{e}$$",
                    "Binomial: $$\\binom{n}{k} = \\frac{n!}{k!(n-k)!}$$",
                    "Text in math: $$\\text{area} = \\pi r^2 \\quad \\text{for } r \\ge 0$$",
                    "Set builder: $$\\{ x \\in \\mathbb{R} \\mid |x| < 1 \\}$$",
                    "Multi formula in one line: $$a^2 + b^2 = c^2$$ and $$e^{i\\pi} + 1 = 0$$ with **bold** between."
                ];
                tests.forEach(t => Harness.addMessage(t, "ai"));
            }
        }
    ]

    function _activeTtsEntry() {
        const pid = VoiceService.liveProvider || VoiceService.ttsProvider || "edge_tts";
        return VoiceService.ttsProviders.find(p => p && p.id === pid) ?? null;
    }

    function sendText(text) {
        const trimmed = text.trim();
        const paths = Harness._pendingAnnotations.map(u => u.replace(/^file:\/\//, ""));
        const payload = paths.length > 0 ? (trimmed.length > 0 ? trimmed + "\n\nAttachments:\n" + paths.join("\n") : paths.join("\n")) : text;

        utils.sendText(payload);
        Harness.clearAnnotations();
    }

    function updateSuggestions() {
        utils.updateSuggestions();
    }

    function handleInputKeyPress(event) {
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
            if (suggestions.visible) {
                utils.handleInputKeyPress(event);
                return;
            }
            if (messageInputField.text.trim().length > 0 || Harness._pendingAnnotations.length > 0 || Harness._pendingAttachments.length > 0) {
                const text = messageInputField.text;
                messageInputField.clear();
                root.sendText(text);
                event.accepted = true;
                return;
            }
        }
        utils.handleInputKeyPress(event);
    }

    function tryPasteAttachment() {
        const clip = (Quickshell.clipboardText ?? "").trim();
        if (clip.includes("file://")) {
            const lines = clip.split(/\r?\n/).map(s => s.trim()).filter(s => s.startsWith("file://"));
            return Harness.addAnnotations(lines);
        }

        const isCliphistBinary = /^\[\[ binary data .+ \]\]$/.test(clip);
        const top = ClipboardService.entries[0];
        if ((clip.length === 0 || isCliphistBinary) && top?.isImage) {
            const imgUri = ClipboardService.latestImageUri();
            if (imgUri.length > 0)
                return Harness.addAnnotations([imgUri]);
        }

        return false;
    }

    Keys.onPressed: event => utils.handleGlobalKey(event)

    ChatUtils {
        id: utils
        inputField: messageInputField
        suggestionsView: suggestions
        scrollView: chatView.listView
        commands: root.allCommands
        commandPrefix: root.commandPrefix
        onExpandRequested: root.expandRequested()
    }

    Connections {
        target: Harness
        function onPermissionAsked(title) {
            utils.notifyPermissionAsked(title);
        }
    }

    Connections {
        target: VoiceService
        function onTranscribed(text) {
            if (VoiceService.liveActive)
                return;
            const cleaned = String(text ?? "").trim();
            if (!cleaned)
                return;
            messageInputField.text = messageInputField.text.length > 0 ? messageInputField.text.trimEnd() + " " + cleaned : cleaned;
            messageInputField.cursorPosition = messageInputField.text.length;
            messageInputField.forceActiveFocus();
        }
    }

    DropArea {
        id: dropArea
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: drop => {
            if (drop.hasUrls && !Harness.addAnnotations(drop.urls)) {
                messageInputField.text += " " + drop.urls.join(" ");
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: root.padding
        opacity: VoiceService.liveActive ? 0 : 1
        visible: opacity > 0.01
        enabled: !VoiceService.liveActive

        Behavior on opacity {
            Anim {
                duration: 280
            }
        }

        ChatView {
            id: chatView
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        DescriptionBox {
            text: utils.suggestionList[suggestions.selectedIndex]?.description ?? ""
            showArrows: utils.suggestionList.length > 1
            pageText: utils.suggestionList.length > suggestions.pageSize ? `${suggestions.pageOffset + 1}-${Math.min(suggestions.pageOffset + suggestions.pageSize, utils.suggestionList.length)}/${utils.suggestionList.length}` : ""
        }

        LayerRect {
            id: entryBg
            colBackground: dropArea.containsDrag ? Colors.colLayer3Active : messageInputField.focus ? Colors.colLayer3 : Colors.colLayer2
            Layout.fillWidth: true
            radius: Rounding.huge
            implicitHeight: Math.max((Harness.pendingElicitation ? elicitComposer.implicitHeight : inputAreaCol.implicitHeight) + Padding.huge, 45)
            clip: true

            ColumnLayout {
                id: inputAreaCol
                visible: !Harness.pendingElicitation
                spacing: Padding.huge
                anchors {
                    fill: parent
                    margins: Padding.normal
                }

                StyledRect {
                    implicitHeight: 50
                    Layout.fillWidth: true
                    radius: Rounding.large
                    color: Colors.colSecondaryContainer
                    visible: Harness.pendingPermission !== null

                    RowLayout {
                        anchors {
                            fill: parent
                            topMargin: Padding.normal
                            bottomMargin: Padding.normal
                            leftMargin: Padding.huge
                            rightMargin: Padding.large
                        }
                        spacing: Padding.small

                        Symbol {
                            icon: "key"
                            iconSize: 20
                            fill: 1
                        }

                        StyledText {
                            Layout.fillWidth: true
                            Layout.rightMargin: Padding.small
                            truncate: true
                            text: (Harness.pendingPermission?.title ?? "") + " needs approval"
                            font: Fonts.request("main", "normal")
                            color: Colors.colOnSecondaryContainer
                        }

                        RippleButtonWithIcon {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            implicitSize: 34
                            materialIcon: "close"
                            downAction: () => Harness.answerPending(false)
                        }

                        RippleButtonWithIcon {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            toggled: true
                            implicitSize: 34
                            materialIcon: "check"
                            downAction: () => Harness.answerPending(true)
                        }

                        RippleButtonWithIcon {
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            implicitSize: 34
                            materialIcon: "done_all"
                            colBackground: Colors.colSuccess
                            iconColor: Colors.colOnSuccess
                            downAction: () => Harness.answerAll()
                        }
                    }
                }

                StyledRect {
                    id: annotationsArea
                    readonly property bool hasAttachments: Harness._pendingAnnotations.length > 0

                    radius: Rounding.large
                    color: Colors.colLayer2
                    Layout.fillWidth: true
                    implicitHeight: hasAttachments ? 75 : 0
                    opacity: hasAttachments ? 1 : 0
                    visible: implicitHeight > 0
                    clip: true
                    // bouncy: false

                    ScrollEdgeFade {
                        target: annotationsList
                        color: Colors.colLayer3
                    }

                    ListView {
                        id: annotationsList
                        anchors.fill: parent
                        anchors.margins: Padding.small
                        orientation: ListView.Horizontal
                        spacing: Padding.small
                        model: ScriptModel {
                            values: Harness._pendingAnnotations.map(uri => {
                                const ext = FileUtils.getEscapedFileExtension(uri).toLowerCase();
                                return {
                                    uri: uri,
                                    extension: ext,
                                    isImage: ["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp", "avif"].includes(ext)
                                };
                            })
                        }
                        delegate: DelegateChooser {
                            role: "isImage"

                            DelegateChoice {
                                roleValue: true
                                AttachmentShell {
                                    required property var modelData
                                    implicitWidth: 75
                                    uri: modelData.uri

                                    Image {
                                        id: thumb
                                        anchors.fill: parent
                                        source: modelData.uri
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        cache: false
                                        sourceSize.width: 150
                                        sourceSize.height: 150

                                        Timer {
                                            interval: 120
                                            repeat: true
                                            running: thumb.status === Image.Error || thumb.status === Image.Null
                                            property int attempts: 0
                                            onTriggered: {
                                                if (++attempts > 15) {
                                                    stop();
                                                    return;
                                                }
                                                const src = thumb.source;
                                                thumb.source = "";
                                                thumb.source = src;
                                            }
                                        }
                                    }
                                }
                            }

                            DelegateChoice {
                                roleValue: false
                                AttachmentShell {
                                    required property var modelData
                                    implicitWidth: 200
                                    uri: modelData.uri

                                    RowLayout {
                                        anchors {
                                            fill: parent
                                            topMargin: Padding.tiny
                                            bottomMargin: Padding.tiny
                                            leftMargin: Padding.large
                                            rightMargin: Padding.large
                                        }
                                        spacing: Padding.large

                                        Rectangle {
                                            width: 45
                                            height: 45
                                            color: Colors.colSecondaryContainer
                                            radius: Rounding.small

                                            Symbol {
                                                anchors.centerIn: parent
                                                icon: "folder"
                                                iconSize: 24
                                                color: Colors.colOnSecondaryContainer
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: FileUtils.getEscapedFileName(modelData.uri)
                                                font: Fonts.request("title", "small")
                                                color: Colors.colOnLayer3
                                                truncate: true
                                            }

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: modelData.extension
                                                font: Fonts.request("normal", "small")
                                                color: Colors.colSubtext
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                FlowButtonGroup {
                    id: suggestions
                    visible: utils.suggestionList.length > 0 && messageInputField.text.length > 0
                    property int selectedIndex: 0
                    property int pageSize: 10
                    property int pageOffset: 0
                    Layout.fillWidth: true
                    spacing: Padding.normal
                    Layout.topMargin: Padding.normal
                    Layout.leftMargin: Padding.small
                    Layout.rightMargin: Padding.small

                    function acceptSuggestion(word) {
                        return utils.acceptSuggestion(word);
                    }

                    function move(delta) {
                        utils.moveSelection(delta);
                    }

                    function acceptSelectedWord() {
                        return utils.acceptSelectedWord();
                    }

                    Repeater {
                        id: suggestionRepeater
                        model: utils.suggestionList.slice(suggestions.pageOffset, suggestions.pageOffset + suggestions.pageSize)
                        delegate: ApiCommandButton {
                            id: commandButton
                            readonly property bool isSelected: suggestions.selectedIndex === suggestions.pageOffset + index
                            colBackground: isSelected ? Colors.colSecondary : Colors.colSecondaryContainer
                            bounce: false
                            contentItem: RowLayout {
                                spacing: Padding.small
                                BlurredImage {
                                    visible: Boolean(modelData.icon)
                                    source: modelData.icon ?? ""
                                    sourceSize: Qt.size(16, 16)
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    fillMode: Image.PreserveAspectFit
                                    blur: false
                                    tintColor: isSelected ? Colors.colOnSecondary : Colors.colOnSecondaryContainer
                                    tintLevel: 1
                                }
                                Symbol {
                                    visible: !modelData.icon && Boolean(modelData.materialIcon)
                                    icon: modelData.materialIcon ?? ""
                                    iconSize: 15
                                    color: isSelected ? Colors.colOnSecondary : Colors.colOnSecondaryContainer
                                }
                                StyledText {
                                    font: Fonts.request("mono", "normal")
                                    color: isSelected ? Colors.colOnSecondary : Colors.colOnSecondaryContainer
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.displayName ?? modelData.name
                                }
                            }
                            onHoveredChanged: if (commandButton.hovered)
                                suggestions.selectedIndex = suggestions.pageOffset + index
                            onClicked: suggestions.acceptSuggestion(modelData.name)
                        }
                    }
                }

                StyledRect {
                    id: attachmentsArea
                    readonly property bool hasPaths: Harness._pendingAttachments.length > 0

                    radius: Rounding.large
                    color: Colors.colLayer2
                    Layout.fillWidth: true
                    implicitHeight: hasPaths ? 40 : 0
                    opacity: hasPaths ? 1 : 0
                    visible: implicitHeight > 0
                    clip: true
                    // bouncy: false

                    ListView {
                        anchors.fill: parent
                        anchors.margins: Padding.small
                        orientation: ListView.Horizontal
                        spacing: Padding.small
                        model: Harness._pendingAttachments

                        delegate: StyledRect {
                            id: attachmentChip
                            required property var modelData
                            readonly property string fileName: FileUtils.fileNameForPath(String(modelData ?? ""))
                            implicitHeight: 30
                            implicitWidth: Math.min(attachmentName.implicitWidth + 76, 260)
                            radius: Rounding.normal
                            color: Colors.colLayer3

                            RowLayout {
                                anchors {
                                    fill: parent
                                    leftMargin: Padding.small
                                    rightMargin: Padding.tiny
                                }
                                spacing: Padding.tiny

                                Symbol {
                                    Layout.preferredWidth: 16
                                    Layout.preferredHeight: 16
                                    icon: "attach_file"
                                    iconSize: 14
                                    fill: 1
                                }

                                StyledText {
                                    id: attachmentName
                                    Layout.fillWidth: true
                                    text: attachmentChip.fileName
                                    font: Fonts.request("main", "small")
                                    color: Colors.colOnLayer3
                                    truncate: true
                                }

                                RippleButtonWithIcon {
                                    implicitSize: 22
                                    materialIcon: "close"
                                    releaseAction: () => Harness.removeAttachment(modelData)
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    spacing: 0

                    BlurredImage {
                        source: Harness.modelIcon(Harness.currentModelId)
                        sourceSize: Qt.size(20, 20)
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        Layout.leftMargin: Padding.small
                        fillMode: Image.PreserveAspectFit
                        blur: false
                        tintColor: Colors.colOnLayer2
                        tintLevel: 1
                    }

                    StyledTextArea {
                        id: messageInputField
                        wrapMode: TextArea.Wrap
                        Layout.fillWidth: true
                        padding: Padding.normal
                        color: Colors.m3.m3onSurfaceVariant
                        placeholderText: Harness.currentModelName ? ("Its " + Harness.currentModelName + " (" + Harness.backend + ")") : ("Ask " + Harness.backend + "...")
                        background: null
                        font: Fonts.request("main", "large")
                        onTextChanged: {
                            if (text.length === 0) {
                                utils.suggestionList = [];
                                return;
                            }
                            root.updateSuggestions();
                        }
                        Keys.onPressed: event => {
                            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) {
                                if (root.tryPasteAttachment()) {
                                    event.accepted = true;
                                    return;
                                }
                            }
                            root.handleInputKeyPress(event);
                        }
                    }

                    RippleButtonWithIcon {
                        materialIcon: "graphic_eq"
                        implicitSize: 35
                        Layout.rightMargin: 4
                        buttonRadius: Rounding.large
                        colBackground: "transparent"
                        toggled: VoiceService.liveActive
                        onClicked: VoiceService.toggleLive({
                            freshSession: false
                        })
                    }

                    RippleButtonWithIcon {
                        materialIcon: "crop_free"
                        implicitSize: 35
                        Layout.rightMargin: 4
                        buttonRadius: Rounding.large
                        colBackground: "transparent"
                        onClicked: Harness.captureWindowAnnotation()
                    }

                    RippleButtonWithIcon {
                        materialIcon: "attach_file"
                        implicitSize: 35
                        Layout.rightMargin: 4
                        buttonRadius: Rounding.large
                        colBackground: "transparent"
                        onClicked: Harness.pickAttachments()
                    }

                    Item {
                        id: sendButton
                        implicitHeight: 50
                        implicitWidth: 50
                        readonly property bool hasContent: messageInputField.text.length > 0 || Harness._pendingAnnotations.length > 0 || Harness._pendingAttachments.length > 0

                        SequentialAnimation {
                            loops: Animation.Infinite
                            running: Harness.isResponding || root.isRecording
                            PropertyAction {
                                target: shape
                                property: "rotation"
                                value: 0
                            }
                            Anim {
                                target: shape
                                property: "rotation"
                                from: 0
                                to: 360
                                duration: 4500
                            }
                            onStopped: shape.rotation = 0
                        }

                        MaterialShape {
                            id: shape
                            implicitSize: 38
                            anchors.centerIn: parent
                            shape: {
                                if (!Harness.isResponding && !sendButton.hasContent)
                                    return MaterialShape.Shape.Cookie6Sided;
                                if (Harness.isResponding)
                                    return MaterialShape.Shape.Cookie12Sided;
                                return MaterialShape.Shape.Clover8Leaf;
                            }
                            color: Colors.colPrimary
                            Behavior on rotation {
                                enabled: !Harness.isResponding
                                Anim {}
                            }
                        }

                        Symbol {
                            text: {
                                if (!Harness.isResponding && !sendButton.hasContent)
                                    return VoiceService.recording ? "stop" : "mic";
                                if (Harness.isResponding)
                                    return "stop";
                                return "arrow_upward";
                            }
                            fill: 1
                            font.pixelSize: 18
                            anchors.centerIn: parent
                            color: Colors.colOnPrimary
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: true
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton

                            onClicked: mouse => {
                                if (VoiceService.liveActive)
                                    return;
                                if (mouse.button === Qt.RightButton) {
                                    if (VoiceService.recording)
                                        VoiceService.cancelStt();
                                    return;
                                }
                                if (Harness.isResponding) {
                                    Harness.stop();
                                } else if (VoiceService.recording) {
                                    VoiceService.stopDictation();
                                } else if (sendButton.hasContent) {
                                    const text = messageInputField.text;
                                    messageInputField.clear();
                                    root.sendText(text);
                                } else {
                                    VoiceService.startDictation();
                                }
                            }
                        }
                    }
                }
            }

            ElicitComposer {
                id: elicitComposer
                visible: !!Harness.pendingElicitation
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Padding.normal
                }
            }
        }
    }

    LiveVoiceView {
        anchors.fill: parent
    }

    component AttachmentShell: Item {
        id: shell
        required property string uri
        default property alias content: body.data

        anchors.top: parent?.top
        anchors.bottom: parent?.bottom

        RippleButtonWithIcon {
            z: 2
            implicitSize: 26
            layerNumber: 2
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: -Padding.small
            materialIcon: "close"
            releaseAction: () => Harness.removeAnnotation(shell.uri)
        }

        StyledRect {
            id: body
            z: 1
            color: Colors.colLayer3
            radius: Rounding.normal
            anchors.fill: parent
            clip: true
        }
    }
}

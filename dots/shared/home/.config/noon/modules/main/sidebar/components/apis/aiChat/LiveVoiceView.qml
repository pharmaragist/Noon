import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

Item {
    id: root

    property string mistMode: "NeuralMist"
    property int bars: 36
    property real listenSensitivity: 0.45
    property real speakSensitivity: 0.65
    property bool showBackButton: true
    property bool showControls: true

    property color mistColor: (VoiceService.liveTranscribing || VoiceService.thinking) ? Colors.colSecondary : VoiceService.liveSpeaking ? Colors.colTertiary : Colors.colPrimary
    property color mistContainer: (VoiceService.liveTranscribing || VoiceService.thinking) ? Colors.colSecondaryContainer : VoiceService.liveSpeaking ? Colors.colTertiaryContainer : Colors.colPrimaryContainer

    Behavior on mistColor {
        ColorAnimation {
            duration: 450
            easing.type: Easing.InOutQuad
        }
    }

    Behavior on mistContainer {
        ColorAnimation {
            duration: 450
            easing.type: Easing.InOutQuad
        }
    }

    readonly property string mistSource: VoiceService.liveSpeaking ? "auto" : (VoiceService.micSource || "alsa_input.pci-0000_00_1f.3.analog-stereo")
    readonly property real mistSensitivity: VoiceService.liveSpeaking ? root.speakSensitivity : root.listenSensitivity
    readonly property bool isBusy: VoiceService.liveTranscribing || VoiceService.thinking
    readonly property bool hasPermission: Harness.pendingPermission !== null
    readonly property bool hasElicitation: Harness.pendingElicitation !== null
    property string _voiceHint: ""
    property int _elicitIndex: 0
    property var _elicitAnswers: ({})

    Connections {
        target: Harness
        function onPendingElicitationChanged() {
            root._elicitIndex = 0;
            root._elicitAnswers = Object.assign({}, Harness.pendingElicitation?.values ?? ({}));
        }
    }

    readonly property var activeTool: {
        if (!VoiceService.thinking)
            return null;
        const ids = Harness.messageIDs || [];
        for (let i = ids.length - 1; i >= 0; i--) {
            const msg = Harness.messageByID[ids[i]];
            if (!msg || msg.role !== "assistant")
                continue;
            const tools = msg.tools || [];
            for (let j = tools.length - 1; j >= 0; j--) {
                const t = tools[j];
                if (t && (t.status === "running" || t.status === "pending"))
                    return t;
            }
            break;
        }
        return null;
    }

    // Voice-native projection of pending elicitation (no chat form widgets)
    readonly property var _elicitQuestions: {
        const el = Harness.pendingElicitation;
        if (!el || !Array.isArray(el.fields))
            return [];
        const filtered = el.fields.filter(f => f && !String(f.key ?? "").endsWith("_custom"));
        return filtered.length > 0 ? filtered : el.fields;
    }
    readonly property var _elicitCurrentField: root._elicitQuestions[Math.min(root._elicitIndex, Math.max(0, root._elicitQuestions.length - 1))] ?? null
    readonly property string _elicitQuestionText: {
        const spec = root._elicitCurrentField?.spec ?? ({});
        return String(spec.description ?? spec.title ?? Harness.pendingElicitation?.message ?? "").trim();
    }
    readonly property var _elicitChoices: {
        const spec = root._elicitCurrentField?.spec ?? ({});
        const raw = NoonUtils.isList(spec.oneOf) ? spec.oneOf
            : NoonUtils.isList(spec.enum) ? spec.enum
            : (spec.type === "array" && NoonUtils.isList(spec.items?.anyOf)) ? spec.items.anyOf
            : [];
        return raw.map(o => typeof o === "object" && o !== null
            ? { value: o.const ?? o.name ?? "", label: o.title ?? o.description ?? String(o.const ?? "") }
            : { value: o, label: String(o) });
    }

    readonly property string phaseLabel: {
        if (root.hasPermission)
            return qsTr("Waiting for permission");
        if (root.hasElicitation)
            return root._elicitQuestions.length > 1
                ? qsTr("%1 / %2").arg(root._elicitIndex + 1).arg(root._elicitQuestions.length)
                : qsTr("Waiting for answer");
        switch (VoiceService.phase) {
        case "listening":
            return qsTr("Listening");
        case "transcribing":
            return qsTr("Transcribing");
        case "thinking":
            return root.activeTool ? qsTr("Using %1").arg(root.activeTool.tool || "tool") : qsTr("Thinking");
        case "speaking":
            return qsTr("Speaking");
        default:
            return "";
        }
    }

    readonly property string phaseDetail: {
        if (root.hasPermission)
            return String(Harness.pendingPermission.title ?? "").trim();
        if (root.activeTool && root.activeTool.input && typeof root.activeTool.input === "object") {
            const inp = root.activeTool.input;
            const preview = inp.command ?? inp.path ?? inp.filePath ?? inp.query ?? inp.pattern ?? "";
            return String(preview).replace(/\s+/g, " ").trim();
        }
        return "";
    }

    opacity: VoiceService.liveActive ? 1 : 0
    visible: opacity > 0.01
    enabled: VoiceService.liveActive

    Behavior on opacity {
        Anim {
            duration: 300
        }
    }

    function _shortVoiceName(voiceId) {
        const s = String(voiceId ?? "").trim();
        if (!s)
            return "";
        const m = s.match(/^[a-z]{2}-[A-Z]{2}-([A-Za-z0-9]+?)(?:Multilingual)?Neural$/);
        return m ? m[1] : s;
    }

    function _activeTtsEntry() {
        const pid = VoiceService.liveProvider || VoiceService.ttsProvider || "edge_tts";
        return VoiceService.ttsProviders.find(p => p && p.id === pid) ?? null;
    }

    function cycleVoice() {
        const entry = _activeTtsEntry();
        const voices = Array.isArray(entry?.voices) ? entry.voices : [];
        if (voices.length === 0)
            return;
        const idx = Math.max(-1, voices.indexOf(VoiceService.liveVoice));
        const next = voices[(idx + 1) % voices.length];
        Mem.options.services.liveVoice.voice = next;
        Mem.options.services.tts.voice = next;
        root._voiceHint = root._shortVoiceName(next);
        voiceHintTimer.restart();
    }

    function answerElicitChoice(choiceValue) {
        const el = Harness.pendingElicitation;
        if (!el)
            return;
        const next = Object.assign({}, root._elicitAnswers);
        const field = root._elicitCurrentField;
        if (field && field.key)
            next[field.key] = field.spec?.type === "array" ? [choiceValue] : choiceValue;
        root._elicitAnswers = next;
        if (root._elicitIndex + 1 < root._elicitQuestions.length) {
            root._elicitIndex += 1;
            return;
        }
        Harness.answerElicitation(true, next);
    }

    function primaryAction() {
        if (VoiceService.listening)
            VoiceService.submitTurn();
        else if (VoiceService.thinking)
            VoiceService.cancelTurn();
        else if (VoiceService.liveSpeaking)
            VoiceService.interruptLive();
    }

    Timer {
        id: voiceHintTimer
        interval: 1800
        onTriggered: root._voiceHint = ""
    }

    Visualizer {
        id: liveMist
        anchors.fill: parent
        active: VoiceService.liveActive
        source: root.mistSource
        sensitivity: root.mistSensitivity
        bars: root.bars
        _mode: root.mistMode
        visualizerColor: Qt.rgba(root.mistColor.r, root.mistColor.g, root.mistColor.b, 0.42)
        secondaryColor: Qt.rgba(Colors.colSecondaryContainer.r, Colors.colSecondaryContainer.g, Colors.colSecondaryContainer.b, 0.38)
        tertiaryColor: Qt.rgba(Colors.colTertiaryContainer.r, Colors.colTertiaryContainer.g, Colors.colTertiaryContainer.b, 0.38)
        peakColor: Qt.rgba(root.mistContainer.r, root.mistContainer.g, root.mistContainer.b, 0.55)
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                VoiceService.stopLive();
            else
                root.primaryAction();
        }
    }

    // Ambient top-center state header with gentle breathing pulse during thinking/tool calls
    ColumnLayout {
        id: stateHeader
        visible: root.phaseLabel.length > 0
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: Padding.large
            leftMargin: Padding.veryhuge
            rightMargin: Padding.veryhuge
        }
        spacing: Padding.tiny

        StyledText {
            id: stateTitle
            Layout.alignment: Qt.AlignHCenter
            text: root.phaseLabel
            opacity: 0.6
            color: Colors.colSubtext
            font: Fonts.request("title", "small")

            SequentialAnimation on opacity {
                running: root.isBusy && !root.hasPermission && !root.hasElicitation
                loops: Animation.Infinite
                alwaysRunToEnd: false
                NumberAnimation {
                    to: 0.32
                    duration: 900
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 0.68
                    duration: 900
                    easing.type: Easing.InOutSine
                }
                onRunningChanged: {
                    if (!running)
                        stateTitle.opacity = 0.6;
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            maximumLineCount: 1
            text: root.phaseDetail
            opacity: root.phaseDetail.length > 0 ? 0.45 : 0
            visible: opacity > 0.01
            color: Colors.colSubtext
            font: Fonts.request("main", "small")

            Behavior on opacity {
                Anim {
                    duration: 200
                }
            }
        }
    }

    // Dedicated voice-native elicitation prompt: no backgrounds, hairline-separated sections
    ColumnLayout {
        id: elicitOverlay
        opacity: root.hasElicitation ? 1 : 0
        visible: opacity > 0.01
        anchors {
            left: parent.left
            right: parent.right
            bottom: bottomControls.top
            leftMargin: Padding.huge
            rightMargin: Padding.huge
            bottomMargin: Padding.veryhuge
        }
        spacing: Padding.normal

        Behavior on opacity {
            Anim {
                duration: 220
            }
        }

        StyledText {
            visible: root._elicitQuestionText.length > 0
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root._elicitQuestionText
            opacity: 0.92
            color: Colors.colOnLayer0
            font: Fonts.request("title", "large")
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Colors.colSubtext
            opacity: 0.2
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: root._elicitChoices
                delegate: ColumnLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 0

                    Rectangle {
                        visible: index > 0
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: Colors.colSubtext
                        opacity: 0.14
                    }

                    RippleButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.max(44, choiceLabel.implicitHeight + Padding.large)
                        implicitHeight: Layout.preferredHeight
                        buttonRadius: Rounding.normal
                        colBackground: "transparent"
                        colBackgroundHover: Qt.rgba(Colors.colOnLayer0.r, Colors.colOnLayer0.g, Colors.colOnLayer0.b, 0.06)
                        colRipple: Qt.rgba(Colors.colOnLayer0.r, Colors.colOnLayer0.g, Colors.colOnLayer0.b, 0.12)
                        downAction: () => root.answerElicitChoice(modelData.value)

                        StyledText {
                            id: choiceLabel
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                leftMargin: Padding.normal
                                rightMargin: Padding.normal
                            }
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            wrapMode: Text.WordWrap
                            text: modelData.label
                            color: Colors.colOnLayer0
                            font: Fonts.request("main", "normal")
                        }
                    }
                }
            }

            RippleButton {
                visible: root._elicitChoices.length === 0
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                implicitHeight: 44
                buttonRadius: Rounding.normal
                colBackground: "transparent"
                colBackgroundHover: Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.1)
                colRipple: Qt.rgba(Colors.colPrimary.r, Colors.colPrimary.g, Colors.colPrimary.b, 0.16)
                downAction: () => Harness.answerElicitation(true, root._elicitAnswers)

                StyledText {
                    anchors.centerIn: parent
                    text: qsTr("Continue")
                    color: Colors.colPrimary
                    font: Fonts.request("main", "normal")
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Colors.colSubtext
            opacity: 0.2
        }

        RippleButton {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            implicitHeight: 40
            buttonRadius: Rounding.normal
            colBackground: "transparent"
            colBackgroundHover: Qt.rgba(Colors.colError.r, Colors.colError.g, Colors.colError.b, 0.1)
            colRipple: Qt.rgba(Colors.colError.r, Colors.colError.g, Colors.colError.b, 0.16)
            downAction: () => Harness.answerElicitation(false)

            StyledText {
                anchors.centerIn: parent
                text: qsTr("Dismiss")
                color: Colors.colError
                font: Fonts.request("main", "small")
            }
        }
    }

    // Transient subtle voice name hint when cycling voices
    StyledText {
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: bottomControls.top
            bottomMargin: Padding.normal
        }
        text: root._voiceHint
        opacity: root._voiceHint.length > 0 && !root.hasElicitation ? 0.55 : 0
        visible: opacity > 0.01
        color: Colors.colSubtext
        font: Fonts.request("main", "small")

        Behavior on opacity {
            Anim {
                duration: 220
            }
        }
    }

    RippleButtonWithIcon {
        visible: root.showBackButton
        anchors {
            top: parent.top
            right: parent.right
            margins: Padding.normal
        }
        implicitSize: 38
        buttonRadius: Rounding.full
        materialIcon: "arrow_back"
        colBackground: Colors.colLayer2
        downAction: () => VoiceService.stopLive()
    }

    RowLayout {
        id: bottomControls
        visible: root.showControls
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: Padding.veryhuge
        }
        spacing: root.hasPermission ? Padding.normal : Padding.large

        RippleButtonWithIcon {
            visible: root.hasPermission
            implicitSize: 44
            buttonRadius: Rounding.full
            materialIcon: "close"
            colBackground: Colors.colErrorContainer
            colBackgroundHover: Colors.colErrorContainerHover
            colRipple: Colors.colErrorContainerActive
            iconColor: Colors.colOnErrorContainer
            downAction: () => Harness.answerPending(false)
        }

        RippleButtonWithIcon {
            visible: root.hasPermission
            implicitSize: 44
            buttonRadius: Rounding.full
            materialIcon: "check"
            colBackground: Colors.colPrimaryContainer
            colBackgroundHover: Colors.colPrimaryContainerHover
            colRipple: Colors.colPrimaryContainerActive
            iconColor: Colors.colOnPrimaryContainer
            downAction: () => Harness.answerPending(true)
        }

        RippleButtonWithIcon {
            visible: root.hasPermission
            implicitSize: 44
            buttonRadius: Rounding.full
            materialIcon: "done_all"
            colBackground: Colors.colTertiaryContainer
            colBackgroundHover: Colors.colTertiaryContainerHover
            colRipple: Colors.colTertiaryContainerActive
            iconColor: Colors.colOnTertiaryContainer
            downAction: () => Harness.answerAll()
        }

        Rectangle {
            visible: root.hasPermission
            implicitWidth: 1
            implicitHeight: 22
            radius: 1
            color: Colors.colSubtext
            opacity: 0.25
        }

        RippleButtonWithIcon {
            implicitSize: 44
            buttonRadius: Rounding.full
            enabled: VoiceService.listening || VoiceService.thinking || VoiceService.liveSpeaking
            toggled: VoiceService.listening
            materialIcon: VoiceService.listening ? "arrow_upward" : VoiceService.thinking ? "stop" : VoiceService.liveSpeaking ? "mic" : "hourglass_top"
            colBackground: VoiceService.thinking ? Colors.colSecondaryContainer : Colors.colTertiaryContainer
            colBackgroundHover: VoiceService.thinking ? Colors.colSecondaryContainerHover : Colors.colTertiaryContainerHover
            colRipple: VoiceService.thinking ? Colors.colSecondaryContainerActive : Colors.colTertiaryContainerActive
            iconColor: VoiceService.listening ? Colors.colOnPrimary : VoiceService.thinking ? Colors.colOnSecondaryContainer : Colors.colOnTertiaryContainer
            downAction: () => root.primaryAction()
        }

        RippleButtonWithIcon {
            implicitSize: 44
            buttonRadius: Rounding.full
            materialIcon: "record_voice_over"
            colBackground: Colors.colSecondaryContainer
            colBackgroundHover: Colors.colSecondaryContainerHover
            colRipple: Colors.colSecondaryContainerActive
            iconColor: Colors.colOnSecondaryContainer
            downAction: () => root.cycleVoice()
        }

        RippleButtonWithIcon {
            implicitSize: 44
            buttonRadius: Rounding.full
            materialIcon: "call_end"
            colBackground: Colors.colErrorContainer
            colBackgroundHover: Colors.colErrorContainerHover
            colRipple: Colors.colErrorContainerActive
            iconColor: Colors.colOnErrorContainer
            downAction: () => VoiceService.stopLive()
        }
    }
}

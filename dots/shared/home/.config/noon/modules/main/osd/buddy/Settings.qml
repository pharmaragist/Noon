import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services
import "moods.js" as Moods

BlobPanel {
    id: root

    property bool requested: false
    property var anchorBlob: null
    property bool suppressed: false
    property var modes: ["bulge", "float"]
    readonly property var opts: Mem.options.buddy
    readonly property string current: opts.style ?? "capsule"
    readonly property var personalityKeys: Object.keys(Mem.store.buddy.personalities ?? {})
    readonly property real panelWidth: 520
    readonly property real panelHeight: contentWrap.implicitHeight + Padding.veryhuge * 2

    signal picked(string style)

    active: root.requested && !root.suppressed
    length: root.horiz ? panelWidth : panelHeight
    depth: root.horiz ? panelHeight : panelWidth
    pos: {
        const b = root.anchorBlob, span = root.horiz ? (root.panel?.width ?? 0) : (root.panel?.height ?? 0);
        if (!b || span <= 0 || isNaN(b.pos))
            return NaN;
        let start = b.pos + b.length + 75;
        if (start + root.length > span)
            start = b.pos - root.length - 75;
        return Math.max(0, Math.min(span - root.length, start));
    }
    dismissOnOutside: true
    focusable: true
    focusItem: contentWrap
    lazy: true

    onDismissed: root.requested = false
    onSuppressedChanged: if (suppressed)
        root.requested = false
    onOpened: {
        const idx = Moods.STYLES.indexOf(root.current);
        if (idx >= 0)
            skinsList.positionViewAtIndex(idx, ListView.Center);
    }

    FocusScope {
        id: contentWrap
        anchors.margins: Padding.veryhuge
        implicitWidth: root.panelWidth - Padding.veryhuge * 2
        implicitHeight: layout.implicitHeight

        Keys.onEscapePressed: root.requested = false

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: Padding.veryhuge

            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.normal

                StyledText {
                    Layout.fillWidth: true
                    text: "Buddy"
                    color: Colors.colOnLayer0
                    font: Fonts.request("banner", "huge")
                }

                StyledSwitch {
                    checked: root.opts.enabled ?? true
                    onClicked: root.opts.enabled = checked
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Padding.huge
                enabled: root.opts.enabled ?? true
                opacity: enabled ? 1 : 0.45

                Behavior on opacity {
                    Anim {}
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Padding.huge

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "mood"
                            text: "Personality"
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: root.personalityKeys
                            currentIndex: Math.max(0, root.personalityKeys.indexOf(root.opts.personality))
                            onCurrentIndexChanged: {
                                const v = root.personalityKeys[currentIndex];
                                if (v && root.opts.personality !== v)
                                    root.opts.personality = v;
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "open_with"
                            text: "Mode"
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: root.modes
                            currentIndex: Math.max(0, root.modes.indexOf(root.opts.mode))
                            onCurrentIndexChanged: {
                                const v = root.modes[currentIndex];
                                if (v && root.opts.mode !== v)
                                    root.opts.mode = v;
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 112
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "schedule"
                            text: "Idle (s)"
                        }

                        StyledSpinBox {
                            Layout.fillWidth: true
                            from: 4
                            to: 60
                            value: Math.round((root.opts.idleActMs ?? 14000) / 1000)
                            onValueChanged: {
                                const ms = value * 1000;
                                if (root.opts.idleActMs !== ms)
                                    root.opts.idleActMs = ms;
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Padding.huge

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "mic"
                            text: "STT Policy"
                            meta: VoiceService.activeSttProvider || ""
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: VoiceService.sttPolicies
                            currentIndex: Math.max(0, VoiceService.sttPolicies.indexOf(VoiceService.sttPolicy))
                            onCurrentIndexChanged: {
                                const v = VoiceService.sttPolicies[currentIndex];
                                if (v && Mem.options.services.stt.policy !== v)
                                    Mem.options.services.stt.policy = v;
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "cloud"
                            text: "STT Provider"
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: VoiceService.availableSttProviders
                            currentIndex: Math.max(0, VoiceService.availableSttProviders.indexOf(VoiceService.sttProvider || "auto"))
                            onCurrentIndexChanged: {
                                const v = VoiceService.availableSttProviders[currentIndex];
                                const next = (!v || v === "auto") ? "" : v;
                                if (Mem.options.services.stt.provider !== next)
                                    Mem.options.services.stt.provider = next;
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Padding.huge

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "record_voice_over"
                            text: "TTS Policy"
                            meta: VoiceService.activeTtsProvider || ""
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: VoiceService.ttsPolicies
                            currentIndex: Math.max(0, VoiceService.ttsPolicies.indexOf(VoiceService.ttsPolicy))
                            onCurrentIndexChanged: {
                                const v = VoiceService.ttsPolicies[currentIndex];
                                if (v && Mem.options.services.tts.policy !== v)
                                    Mem.options.services.tts.policy = v;
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "cloud"
                            text: "TTS Provider"
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: VoiceService.availableTtsProviders
                            currentIndex: Math.max(0, VoiceService.availableTtsProviders.indexOf(VoiceService.ttsProvider || "auto"))
                            onCurrentIndexChanged: {
                                const v = VoiceService.availableTtsProviders[currentIndex];
                                const next = (!v || v === "auto") ? "" : v;
                                if (Mem.options.services.tts.provider !== next)
                                    Mem.options.services.tts.provider = next;
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Padding.huge

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        spacing: Padding.small

                        LabelRow {
                            icon: "volume_up"
                            text: "TTS Mode"
                        }

                        StyledComboBox {
                            Layout.fillWidth: true
                            _model: VoiceService.ttsModes
                            currentIndex: Math.max(0, VoiceService.ttsModes.indexOf(VoiceService.ttsMode))
                            onCurrentIndexChanged: {
                                const v = VoiceService.ttsModes[currentIndex];
                                if (v && Mem.options.services.tts.mode !== v)
                                    Mem.options.services.tts.mode = v;
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Padding.veryhuge

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Padding.verysmall

                        LabelRow {
                            icon: "aspect_ratio"
                            text: "Size"
                            meta: `${root.opts.size ?? 55}px`
                        }

                        StyledSlider {
                            Layout.fillWidth: true
                            from: 28
                            to: 96
                            value: root.opts.size ?? 55
                            onMoved: root.opts.size = Math.round(value)
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Padding.verysmall

                        LabelRow {
                            icon: "chat_bubble"
                            text: "Bubble"
                            meta: `${((root.opts.bubbleMs ?? 3400) / 1000).toFixed(1)}s`
                        }

                        StyledSliderStops {
                            Layout.fillWidth: true
                            from: 1500
                            to: 8000
                            step: 500
                            value: root.opts.bubbleMs ?? 3400
                            onMoved: root.opts.bubbleMs = Math.round(value)
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Padding.small

                LabelRow {
                    icon: "palette"
                    text: "Skins"
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 66

                    ListView {
                        id: skinsList
                        anchors.fill: parent
                        orientation: ListView.Horizontal
                        spacing: Padding.small
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: Moods.STYLES

                        delegate: StyleTile {
                            required property string modelData
                            style: modelData
                        }
                    }

                    ScrollEdgeFade {
                        anchors.fill: parent
                        target: skinsList
                        vertical: false
                        z: 1
                    }

                    WheelHandler {
                        target: null
                        onWheel: event => {
                            const delta = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y;
                            const maxX = Math.max(0, skinsList.contentWidth - skinsList.width);
                            skinsList.contentX = Math.max(0, Math.min(maxX, skinsList.contentX - delta * 0.8));
                            event.accepted = true;
                        }
                    }
                }
            }
        }
    }

    component LabelRow: RowLayout {
        id: labelRow
        property string icon: ""
        property string text: ""
        property string meta: ""

        Layout.fillWidth: true
        spacing: Padding.small

        Symbol {
            text: labelRow.icon
            font.pixelSize: 16
            color: Colors.colSubtext
        }

        StyledText {
            Layout.fillWidth: true
            text: labelRow.text
            color: Colors.colOnLayer2
            font.pixelSize: Fonts.sizes.small
        }

        StyledText {
            visible: !!labelRow.meta
            text: labelRow.meta
            color: Colors.colOnLayer0
            font.pixelSize: Fonts.sizes.small
            font.features: ({
                    tnum: 1
                })
        }
    }

    component StyleTile: StyledRect {
        id: tile
        property string style: ""
        readonly property bool selected: root.current === style
        implicitWidth: 68
        implicitHeight: 66
        radius: selected ? Rounding.full : Rounding.large
        color: selected ? Colors.colPrimaryContainer : tileArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer2
        scale: tileArea.pressed ? 0.94 : 1

        Behavior on radius {
            Anim {}
        }

        Behavior on color {
            CAnim {}
        }

        Behavior on scale {
            Anim {}
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Padding.tiny

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 2
                scale: tile.selected ? 1.06 : 1

                Behavior on scale {
                    Anim {}
                }

                Repeater {
                    model: [-1, 1]

                    Eye {
                        required property int modelData
                        side: modelData
                        eyeSize: 17
                        style: tile.style
                        mood: "neutral"
                        eyeColor: tile.selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.style.charAt(0).toUpperCase() + tile.style.slice(1)
                color: tile.selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                font: Fonts.request("main", "verysmall")
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.picked(tile.style)
        }
    }
}

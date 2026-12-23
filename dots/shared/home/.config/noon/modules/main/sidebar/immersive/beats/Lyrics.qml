import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.services
import qs.common
import qs.common.widgets
import "./"

Item {
    id: root

    visible: opacity > 0
    opacity: (showContent || showPlaceholder) ? 1 : 0

    property bool alwaysShow: false
    readonly property bool isSynced: lines.some(l => l.t > 0)
    readonly property var displayLines: lines
    readonly property bool showContent: displayLines.length > 0 && (alwaysShow || Mem.beats.options.showLyrics)
    readonly property bool showPlaceholder: alwaysShow && displayLines.length === 0
    property int currentLine: -1
    property real lineProgress: 0
    property var lines: []

    // Internal clock-smoothing state
    property real _anchorPos: 0
    property double _anchorTime: 0
    property real _lastRawPos: -1

    // Responsive metrics & cached fonts (avoids per-delegate font lookups)
    readonly property real horizontalInset: Math.max(Padding.large * 1.5, width * 0.07)
    readonly property int lyricFontSize: Math.max(44, Math.min(55, Math.round(height * 0.04)))
    readonly property int lineSpacing: isSynced ? Math.max(28, Math.round(height * 0.04)) : Math.max(18, Math.round(height * 0.022))

    readonly property font normalFont: Fonts.request("lyrics", "title", {
        pixelSize: lyricFontSize,
        weight: Font.Medium
    })
    readonly property font activeFont: Fonts.request("lyrics", "title", {
        pixelSize: lyricFontSize,
        weight: Font.Bold
    })

    Behavior on opacity {
        Anim {}
    }

    function isRtlText(str) {
        return /[\u0591-\u07FF\u200F\u202B\u202E\uFB1D-\uFDFD\uFE70-\uFEFC]/.test(str || "");
    }

    function parseLyrics(text, synced) {
        if (!text)
            return [];

        const rawLines = text.split("\n");
        const result = [];

        for (let i = 0; i < rawLines.length; i++) {
            const l = rawLines[i];
            if (!l)
                continue;

            if (synced) {
                if (l[0] === "[" && l.indexOf("]") > 0) {
                    const closeIdx = l.indexOf("]");
                    const timeStr = l.substring(1, closeIdx);
                    const lyricsStr = l.substring(closeIdx + 1).trim();

                    if (!lyricsStr)
                        continue;

                    const splitTime = timeStr.split(":");
                    if (splitTime.length === 2) {
                        result.push({
                            t: parseInt(splitTime[0]) * 60 + parseFloat(splitTime[1]),
                            s: lyricsStr,
                            rtl: isRtlText(lyricsStr)
                        });
                    }
                }
            } else {
                const plainStr = l.trim();
                if (plainStr) {
                    result.push({
                        t: 0,
                        s: plainStr,
                        rtl: isRtlText(plainStr)
                    });
                }
            }
        }
        return result;
    }

    function resetSyncState() {
        currentLine = -1;
        lineProgress = 0;
        _anchorPos = 0;
        _anchorTime = 0;
        _lastRawPos = -1;
    }

    function updateLyrics() {
        const parsedSynced = parseLyrics(BeatsService.lyricText, true);
        lines = parsedSynced.length > 0 ? parsedSynced : parseLyrics(BeatsService.lyricText, false);
        resetSyncState();
        list.currentIndex = 0;
    }

    Component.onCompleted: updateLyrics()

    Connections {
        target: BeatsService
        function onLyricTextChanged() {
            updateLyrics();
        }
    }

    Connections {
        target: MediaPlayerService
        function onTitleChanged() {
            lines = [];
            resetSyncState();
            NoonUtils.inlineTimer(() => updateLyrics(), 500);
        }
    }

    Timer {
        running: root.isSynced && root.showContent && (MediaPlayerService.player?.isPlaying ?? true)
        interval: 33
        repeat: true
        onTriggered: {
            const player = MediaPlayerService.player;
            if (!player)
                return;

            const rawPos = player.position;
            const now = Date.now();

            if (rawPos !== _lastRawPos) {
                _lastRawPos = rawPos;
                _anchorPos = rawPos;
                _anchorTime = now;
            }

            const elapsed = (now - _anchorTime) / 1000.0;
            const isPlaying = player.isPlaying ?? player.playing ?? true;
            const smoothPos = (isPlaying && elapsed < 1.2) ? (_anchorPos + elapsed) : rawPos;

            const pos = smoothPos + 0.08;

            let lo = 0;
            let hi = lines.length - 1;
            let idx = -1;
            while (lo <= hi) {
                const mid = (lo + hi) >> 1;
                if (lines[mid].t <= pos) {
                    idx = mid;
                    lo = mid + 1;
                } else {
                    hi = mid - 1;
                }
            }

            if (idx !== currentLine) {
                currentLine = idx;
                if (idx >= 0)
                    list.currentIndex = idx;
            }

            if (idx >= 0) {
                const start = lines[idx].t;
                const nextT = (idx + 1 < lines.length) ? lines[idx + 1].t : (start + 5.0);
                const maxNaturalSpan = Math.max(1.8, lines[idx].s.length * 0.09);
                const span = Math.max(0.25, Math.min(nextT - start, maxNaturalSpan));
                root.lineProgress = Math.max(0, Math.min(1, (pos - start) / span));
            } else {
                root.lineProgress = 0;
            }
        }
    }

    // Empty-state placeholder when alwaysShow is enabled
    ColumnLayout {
        anchors.centerIn: parent
        spacing: Padding.normal
        visible: opacity > 0
        opacity: root.showPlaceholder ? 0.65 : 0

        Behavior on opacity {
            Anim {}
        }

        Symbol {
            Layout.alignment: Qt.AlignHCenter
            fill: 0
            font.pixelSize: 48
            text: "lyrics"
            color: MediaPlayerService?.colors.colSubtext ?? MediaPlayerService?.colors.colOnLayer2
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: "No lyrics available"
            font: Fonts.request("title", 20, {
                weight: Font.Medium
            })
            color: MediaPlayerService?.colors.colSubtext ?? MediaPlayerService?.colors.colOnLayer2
        }
    }

    Item {
        id: viewContainer
        anchors.fill: parent
        visible: root.showContent
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: LinearGradient {
                width: viewContainer.width
                height: viewContainer.height
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 0.16
                        color: "black"
                    }
                    GradientStop {
                        position: 0.84
                        color: "black"
                    }
                    GradientStop {
                        position: 1.0
                        color: "transparent"
                    }
                }
            }
        }

        ListView {
            id: list
            anchors.fill: parent
            interactive: !root.isSynced
            spacing: root.lineSpacing
            model: root.displayLines
            clip: true
            cacheBuffer: height

            topMargin: root.isSynced ? 0 : Math.round(height * 0.12)
            bottomMargin: root.isSynced ? 0 : Math.round(height * 0.12)

            highlightMoveDuration: 320
            highlightMoveVelocity: -1
            preferredHighlightBegin: height / 2 - (currentItem ? currentItem.height / 2 : 0)
            preferredHighlightEnd: height / 2 + (currentItem ? currentItem.height / 2 : 0)
            highlightRangeMode: root.isSynced ? ListView.StrictlyEnforceRange : ListView.ApplyRange

            delegate: Item {
                id: lineItem
                required property int index
                required property var modelData

                readonly property bool active: root.isSynced && index === root.currentLine
                readonly property bool isRtl: !!modelData.rtl
                readonly property int dist: root.currentLine >= 0 ? Math.abs(index - root.currentLine) : 0

                width: list.width
                height: baseText.implicitHeight

                transformOrigin: root.isSynced ? (isRtl ? Item.Right : Item.Left) : Item.Center
                scale: active ? 1.04 : 1.0
                opacity: active || !root.isSynced ? 1.0 : Math.max(0.15, 0.65 - dist * 0.12)

                Behavior on opacity {
                    Anim {}
                }
                Behavior on scale {
                    Anim {}
                }

                layer.enabled: root.isSynced && dist > 0 && dist <= 3
                layer.effect: StyledFastBlur {
                    radius: Math.min(20, dist * 4)
                    transparentBorder: true
                }

                StyledText {
                    id: baseText
                    width: parent.width
                    leftPadding: root.horizontalInset
                    rightPadding: root.horizontalInset

                    text: lineItem.modelData.s
                    font: lineItem.active ? root.activeFont : root.normalFont
                    lineHeight: 1.2
                    color: MediaPlayerService?.colors.colOnLayer2
                    opacity: lineItem.active ? 0.35 : 1.0
                    wrapMode: Text.WordWrap
                    horizontalAlignment: root.isSynced ? (lineItem.isRtl ? Text.AlignRight : Text.AlignLeft) : Text.AlignHCenter
                }

                // Progressive fill overlay (left-to-right for LTR, right-to-left for RTL)
                Loader {
                    id: fillLoader
                    active: lineItem.active
                    readonly property real fillWidth: lineItem.active ? baseText.paintedWidth * root.lineProgress : 0

                    x: lineItem.isRtl ? (lineItem.width - root.horizontalInset - fillWidth) : root.horizontalInset
                    y: 0
                    width: fillWidth
                    height: lineItem.height

                    sourceComponent: Item {
                        clip: true

                        StyledText {
                            x: -fillLoader.x
                            y: 0
                            width: lineItem.width
                            height: lineItem.height
                            leftPadding: root.horizontalInset
                            rightPadding: root.horizontalInset

                            text: baseText.text
                            font: baseText.font
                            lineHeight: baseText.lineHeight
                            color: baseText.color
                            wrapMode: Text.WordWrap
                            horizontalAlignment: baseText.horizontalAlignment
                        }
                    }
                }
            }
        }
    }
}

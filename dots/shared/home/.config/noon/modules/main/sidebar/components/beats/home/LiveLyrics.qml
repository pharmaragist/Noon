import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris
import qs.services
import qs.common
import qs.common.widgets

Item {
    id: root

    z: -1
    visible: opacity > 0
    anchors.fill: parent
    anchors.margins: -Padding.large
    opacity: showContent ? 1 : 0

    readonly property bool isSynced: lines.some(l => l.t > 0)
    readonly property var displayLines: lines
    readonly property bool showContent: displayLines.length > 0 && Mem.options.beats.showLyrics
    property int currentLine: -1
    property real lineProgress: 0
    property var lines: []

    property real _anchorPos: 0
    property double _anchorTime: 0
    property real _lastRawPos: -1

    readonly property real horizontalInset: Math.max(Padding.large, width * 0.06)
    readonly property int lyricFontSize: Math.max(22, Math.min(32, Math.round(height * 0.055)))
    readonly property int lineSpacing: isSynced ? Math.max(18, Math.round(height * 0.04)) : Math.max(12, Math.round(height * 0.024))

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
        }
    }

    Timer {
        running: root.visible && root.showContent && root.isSynced && MediaPlayerService.player?.playbackState === MprisPlaybackState.Playing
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
            const smoothPos = elapsed < 1.2 ? (_anchorPos + elapsed) : rawPos;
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

    Item {
        id: viewContainer
        anchors.fill: parent
        visible: root.showContent
        layer.enabled: root.showContent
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
                        position: 0.28
                        color: "black"
                    }
                    GradientStop {
                        position: 0.72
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
            reuseItems: true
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

                layer.enabled: root.isSynced && dist > 0 && dist <= 2
                layer.effect: StyledFastBlur {
                    radius: Math.min(10, dist * 3)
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

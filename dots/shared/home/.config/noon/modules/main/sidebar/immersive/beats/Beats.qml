import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.common
import qs.common.widgets
import "./" as UI

ImmersiveScreen {
    id: root
    colors: MediaPlayerService?.colors
    readonly property bool hasLyrics: (BeatsService?.lyricText ?? "").trim().length > 0
    property int rightPageIndex: 0
    property bool _ready: false
    property bool _userPinnedTracks: false

    function switchRightPage(idx, fromUser = true) {
        const clamped = Math.max(0, Math.min(1, idx));
        if (fromUser)
            _userPinnedTracks = (clamped === 1);

        if (clamped === root.rightPageIndex)
            return;
        root.rightPageIndex = clamped;
        rightStack.replace(null, clamped === 0 ? lyricsPage : tracksPage);
    }

    onHasLyricsChanged: {
        if (!_ready)
            return;
        if (!hasLyrics) {
            switchRightPage(1, false);
        } else if (!_userPinnedTracks) {
            switchRightPage(0, false);
        }
    }

    Component.onCompleted: {
        const startIdx = hasLyrics ? 0 : 1;
        rightPageIndex = startIdx;
        rightStack.replace(null, startIdx === 0 ? lyricsPage : tracksPage, {}, StackView.Immediate);
        _ready = true;
    }

    BlurredImage {
        z: 0
        anchors.fill: parent
        blur: true
        tintColor: Qt.darker(root.colors.colShadow, 2.45)
        tintLevel: 0.65
        source: MediaPlayerService?.artUrl
    }

    ShapeBackdrop {
        z: 1
        rotate: true
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: -120
        color: root.colors.colSecondaryContainer
        implicitSize: 340
        opacity: 0.15
        _shape: "Oval"
    }

    ShapeBackdrop {
        z: 1
        rotate: true
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.margins: -120
        color: root.colors.colSecondaryContainer
        implicitSize: 400
        opacity: 0.15
    }

    ColumnLayout {
        z: 2
        anchors.fill: parent
        anchors.margins: 50
        anchors.leftMargin: 100
        anchors.rightMargin: 100
        spacing: Padding.huge

        // Header
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Padding.large

            StyledText {
                Layout.fillWidth: true
                text: "Beats"
                font: Fonts.request("banner", 50)
                color: root.colors.colOnSurfaceVariant
            }

            UI.PlayerSelector {
                colors: root.colors
            }
        }

        // Main 50/50 split
        RowLayout {
            id: mainRow
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Padding.huge

            // Left pane: Cover art + controls
            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.maximumWidth: Math.min(740, (mainRow.width - mainRow.spacing) / 1.85)
                Layout.rightMargin: Padding.silly
                spacing: Padding.silly

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: coverArt.implicitSize
                    implicitHeight: coverArt.implicitSize

                    StyledRectangularShadow {
                        target: coverArt
                        color: root.colors.colShadow
                        blur: 40
                    }

                    MusicCoverArt {
                        id: coverArt
                        anchors.centerIn: parent
                        implicitSize: 500
                        clip: true
                        radius: Rounding.veryhuge
                    }
                }

                Spacer {}

                UI.Controls {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    Layout.preferredWidth: coverArt.implicitSize
                    Layout.maximumWidth: coverArt.implicitSize
                }
            }

            // Right pane: StyledStackView (Lyrics / Tracks)
            StyledStackView {
                id: rightStack
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                clip: true

                Component {
                    id: lyricsPage
                    UI.Lyrics {
                        alwaysShow: true
                    }
                }

                Component {
                    id: tracksPage
                    UI.Tracks {
                        colors: root.colors
                    }
                }
            }
        }
    }

    // Screen-edge 4px vertical indicator with flick / wheel resistance
    Item {
        id: pageRail
        z: 3
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 48
        height: 240

        property real _wheelAccum: 0
        property real _dragOffset: 0
        readonly property real _resistanceThreshold: 55
        readonly property real _wheelThreshold: 120

        Timer {
            id: wheelResetTimer
            interval: 250
            onTriggered: pageRail._wheelAccum = 0
        }

        Rectangle {
            id: track
            anchors.centerIn: parent
            width: 4
            height: 200
            radius: Rounding.full
            color: root.colors.colOnLayer2
            opacity: railMouse.containsMouse || railMouse.pressed ? 0.35 : 0.18

            Behavior on opacity {
                Anim {}
            }

            Rectangle {
                width: 4
                height: track.height / 2
                radius: Rounding.full
                color: root.colors.colPrimary

                readonly property real baseY: root.rightPageIndex * (track.height - height)
                y: Math.max(0, Math.min(track.height - height, baseY + pageRail._dragOffset))

                Behavior on y {
                    Anim {}
                }
            }
        }

        MouseArea {
            id: railMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            property real pressY: 0
            property bool switchedInDrag: false

            onPressed: mouse => {
                pressY = mouse.y;
                switchedInDrag = false;
            }

            onPositionChanged: mouse => {
                if (!pressed || switchedInDrag)
                    return;

                const dy = mouse.y - pressY;
                pageRail._dragOffset = Math.max(-18, Math.min(18, dy * 0.28));

                if (dy > pageRail._resistanceThreshold && root.rightPageIndex === 0) {
                    switchedInDrag = true;
                    pageRail._dragOffset = 0;
                    root.switchRightPage(1);
                } else if (dy < -pageRail._resistanceThreshold && root.rightPageIndex === 1) {
                    switchedInDrag = true;
                    pageRail._dragOffset = 0;
                    root.switchRightPage(0);
                }
            }

            onReleased: mouse => {
                pageRail._dragOffset = 0;
                if (!switchedInDrag && Math.abs(mouse.y - pressY) < 8)
                    root.switchRightPage(mouse.y < height / 2 ? 0 : 1);
            }

            onCanceled: pageRail._dragOffset = 0

            onWheel: wheel => {
                pageRail._wheelAccum += wheel.angleDelta.y;
                wheelResetTimer.restart();

                if (pageRail._wheelAccum <= -pageRail._wheelThreshold) {
                    pageRail._wheelAccum = 0;
                    root.switchRightPage(1);
                } else if (pageRail._wheelAccum >= pageRail._wheelThreshold) {
                    pageRail._wheelAccum = 0;
                    root.switchRightPage(0);
                }
            }
        }
    }
}

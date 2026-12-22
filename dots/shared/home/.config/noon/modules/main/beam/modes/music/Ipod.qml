import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.common
import qs.common.widgets
import qs.common.functions
import qs.services

Item {
    id: root

    property var facade: null
    readonly property MprisPlayer player: facade?.player ?? MediaPlayerService.player
    readonly property var colors: facade?.colors ?? MediaPlayerService?.colors
    readonly property int playerCount: facade?.playerCount ?? (MediaPlayerService?.players?.length ?? 0)
    readonly property int playerIndex: MediaPlayerService?.selectedPlayerIndex ?? 0
    readonly property real progress: facade?.progress ?? (player?.length ? Math.max(0, Math.min(1, player.position / player.length)) : 0)
    readonly property string trackTitle: facade?.trackTitle ?? (TextUtils.cleanMusicTitle(player?.trackTitle) || "Unknown Track")
    readonly property string trackArtist: facade?.trackArtist ?? (TextUtils.cleanMusicTitle(player?.trackArtist) || "Unknown Artist")
    readonly property string trackAlbum: TextUtils.cleanMusicTitle(player?.trackAlbum) || ""
    readonly property bool isPlaying: player?.playbackState === MprisPlaybackState.Playing

    property bool menuOpen: false
    property string activeButton: ""
    property real lastWheelAngle: 0

    implicitWidth: 236
    implicitHeight: 386
    width: 236
    height: 386

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(seconds || 0));
        const mins = Math.floor(total / 60);
        const secs = total % 60;
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function seekToRatio(ratio) {
        const clamped = Math.max(0, Math.min(1, ratio));
        if (root.facade && typeof root.facade.seekRatio === "function") {
            root.facade.seekRatio(clamped);
        } else if (root.player && root.player.length > 0 && root.player.canSeek) {
            root.player.position = clamped * root.player.length;
        }
    }

    function triggerButton(name) {
        if (name === "menu") {
            if (root.playerCount > 1)
                root.menuOpen = !root.menuOpen;
        } else if (name === "prev") {
            root.player?.previous();
        } else if (name === "next") {
            root.player?.next();
        } else if (name === "play") {
            root.player?.togglePlaying();
        } else if (name === "center") {
            if (root.menuOpen)
                root.menuOpen = false;
            else
                root.player?.togglePlaying();
        }
    }

    Rectangle {
        id: chassisOuter
        anchors.fill: parent
        radius: 20
        border.width: 1
        border.color: "#8e939a"
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#c9ccd1"
            }
            GradientStop {
                position: 0.06
                color: "#e9ebee"
            }
            GradientStop {
                position: 0.5
                color: "#f6f7f9"
            }
            GradientStop {
                position: 0.94
                color: "#e3e5e9"
            }
            GradientStop {
                position: 1.0
                color: "#b6bac0"
            }
        }

        Rectangle {
            id: chassisInner
            anchors.fill: parent
            anchors.margins: 4
            radius: 17
            border.width: 1
            border.color: "#d4d7dc"
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "#f7f8fa"
                }
                GradientStop {
                    position: 0.45
                    color: "#ffffff"
                }
                GradientStop {
                    position: 1.0
                    color: "#eaecf0"
                }
            }

            Rectangle {
                id: lcdBezel
                anchors.top: parent.top
                anchors.topMargin: 18
                anchors.horizontalCenter: parent.horizontalCenter
                width: 188
                height: 150
                radius: 8
                border.width: 1
                border.color: "#60646b"
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: "#8d9299"
                    }
                    GradientStop {
                        position: 1.0
                        color: "#b8bcc2"
                    }
                }

                Rectangle {
                    id: lcdScreen
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 4
                    clip: true
                    border.width: 1
                    border.color: "#4d5662"
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: "#ccd8e8"
                        }
                        GradientStop {
                            position: 0.5
                            color: "#bcc9db"
                        }
                        GradientStop {
                            position: 1.0
                            color: "#b0bed1"
                        }
                    }

                    Item {
                        id: lcdHeader
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 22

                        Canvas {
                            id: statusGlyph
                            anchors.left: parent.left
                            anchors.leftMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10
                            height: 10
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.fillStyle = "#1b2026";
                                if (root.isPlaying) {
                                    ctx.beginPath();
                                    ctx.moveTo(1, 1);
                                    ctx.lineTo(9, 5);
                                    ctx.lineTo(1, 9);
                                    ctx.closePath();
                                    ctx.fill();
                                } else {
                                    ctx.fillRect(1, 1, 3, 8);
                                    ctx.fillRect(6, 1, 3, 8);
                                }
                            }
                            Connections {
                                target: root
                                function onIsPlayingChanged() {
                                    statusGlyph.requestPaint();
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: root.menuOpen ? "Sources" : "Now Playing"
                            color: "#1b2026"
                            font.family: "Chicago, Helvetica Neue, Sans"
                            font.pixelSize: 12
                            font.bold: true
                        }

                        Canvas {
                            anchors.right: parent.right
                            anchors.rightMargin: 7
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 10
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.clearRect(0, 0, width, height);
                                ctx.strokeStyle = "#1b2026";
                                ctx.lineWidth = 1;
                                ctx.strokeRect(0.5, 0.5, 16, 9);
                                ctx.fillStyle = "#1b2026";
                                ctx.fillRect(17, 2.5, 2, 5);
                                for (let i = 0; i < 4; i++) {
                                    ctx.fillRect(2 + i * 3.5, 2, 2.5, 6);
                                }
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: 1
                            color: "#1b2026"
                        }
                    }

                    Item {
                        id: nowPlayingView
                        visible: !root.menuOpen
                        anchors.top: lcdHeader.bottom
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right

                        Text {
                            anchors.top: parent.top
                            anchors.topMargin: 5
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            text: root.playerCount > 0 ? (root.playerIndex + 1) + " of " + root.playerCount : ""
                            color: "#1b2026"
                            font.family: "Helvetica Neue, Sans"
                            font.pixelSize: 10
                            font.bold: true
                            font.features: ({
                                    "tnum": 1
                                })
                        }

                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.verticalCenterOffset: -4
                            spacing: 2

                            Text {
                                Layout.maximumHeight: 18
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: root.trackTitle
                                color: "#1b2026"
                                font.family: "Helvetica Neue, Sans"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: root.trackArtist
                                color: "#1b2026"
                                font.family: "Helvetica Neue, Sans"
                                font.pixelSize: 11
                                Layout.maximumHeight: 18
                            }

                            Text {
                                visible: root.trackAlbum.length > 0
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: root.trackAlbum
                                color: "#2b323b"
                                font.family: "Helvetica Neue, Sans"
                                font.pixelSize: 10
                                Layout.maximumHeight: 18
                            }
                        }

                        Item {
                            id: lcdProgressContainer
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.bottomMargin: 8
                            height: 28

                            Rectangle {
                                id: lcdProgressTrack
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                height: 10
                                color: "transparent"
                                border.width: 1
                                border.color: "#1b2026"

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 1
                                    width: Math.max(0, (parent.width - 2) * root.progress)
                                    color: "#1b2026"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => root.seekToRatio(mouse.x / width)
                                    onPositionChanged: mouse => {
                                        if (pressed)
                                            root.seekToRatio(mouse.x / width);
                                    }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.bottom: parent.bottom
                                text: root.formatTime(root.player?.position ?? 0)
                                color: "#1b2026"
                                font.family: "Helvetica Neue, Sans"
                                font.pixelSize: 10
                                font.bold: true
                                font.features: ({
                                        "tnum": 1
                                    })
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                text: {
                                    const len = root.player?.length ?? 0;
                                    if (len <= 0)
                                        return "-0:00";
                                    const pos = root.player?.position ?? 0;
                                    return "-" + root.formatTime(Math.max(0, len - pos));
                                }
                                color: "#1b2026"
                                font.family: "Helvetica Neue, Sans"
                                font.pixelSize: 10
                                font.bold: true
                                font.features: ({
                                        "tnum": 1
                                    })
                            }
                        }
                    }

                    Column {
                        visible: root.menuOpen
                        anchors.top: lcdHeader.bottom
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right

                        Repeater {
                            model: MediaPlayerService?.players

                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool selected: index === root.playerIndex

                                width: lcdScreen.width
                                height: 22
                                color: selected ? "#1b2026" : "transparent"

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.right: chevronText.left
                                    anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: modelData?.identity || ("Player " + (index + 1))
                                    color: parent.selected ? "#ccd8e8" : "#1b2026"
                                    font.family: "Helvetica Neue, Sans"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                Text {
                                    id: chevronText
                                    anchors.right: parent.right
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: ">"
                                    color: parent.selected ? "#ccd8e8" : "#1b2026"
                                    font.family: "Helvetica Neue, Sans"
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        MediaPlayerService.selectedPlayerIndex = index;
                                        root.menuOpen = false;
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item {
                id: wheelAssembly
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 22
                anchors.horizontalCenter: parent.horizontalCenter
                width: 170
                height: 170

                Canvas {
                    id: buttonRingCanvas
                    anchors.fill: parent

                    onPaint: {
                        const ctx = getContext("2d");
                        const cx = width / 2;
                        const cy = height / 2;
                        const outerR = width / 2 - 1;
                        const innerR = 60;

                        ctx.clearRect(0, 0, width, height);

                        const baseGrad = ctx.createLinearGradient(0, 0, 0, height);
                        baseGrad.addColorStop(0, "#f5f6f8");
                        baseGrad.addColorStop(1, "#e2e4e8");
                        ctx.beginPath();
                        ctx.arc(cx, cy, outerR, 0, Math.PI * 2);
                        ctx.fillStyle = baseGrad;
                        ctx.fill();

                        const segments = [
                            {
                                name: "menu",
                                start: -135,
                                end: -45
                            },
                            {
                                name: "next",
                                start: -45,
                                end: 45
                            },
                            {
                                name: "play",
                                start: 45,
                                end: 135
                            },
                            {
                                name: "prev",
                                start: 135,
                                end: 225
                            }
                        ];

                        for (let i = 0; i < segments.length; i++) {
                            const seg = segments[i];
                            if (root.activeButton === seg.name) {
                                ctx.beginPath();
                                ctx.arc(cx, cy, outerR, seg.start * Math.PI / 180, seg.end * Math.PI / 180);
                                ctx.arc(cx, cy, innerR, seg.end * Math.PI / 180, seg.start * Math.PI / 180, true);
                                ctx.closePath();
                                ctx.fillStyle = "rgba(0, 0, 0, 0.08)";
                                ctx.fill();
                            }
                        }

                        ctx.strokeStyle = "#a7acb3";
                        ctx.lineWidth = 1;
                        ctx.beginPath();
                        ctx.arc(cx, cy, outerR, 0, Math.PI * 2);
                        ctx.stroke();

                        ctx.beginPath();
                        ctx.arc(cx, cy, innerR, 0, Math.PI * 2);
                        ctx.stroke();

                        const seamAngles = [45, 135, 225, 315];
                        ctx.strokeStyle = "#b5bac1";
                        ctx.lineWidth = 1;
                        for (let j = 0; j < seamAngles.length; j++) {
                            const rad = seamAngles[j] * Math.PI / 180;
                            ctx.beginPath();
                            ctx.moveTo(cx + Math.cos(rad) * innerR, cy + Math.sin(rad) * innerR);
                            ctx.lineTo(cx + Math.cos(rad) * outerR, cy + Math.sin(rad) * outerR);
                            ctx.stroke();
                        }

                        ctx.fillStyle = "#8a8f96";
                        ctx.font = "600 9px 'Helvetica Neue', sans-serif";
                        ctx.textAlign = "center";
                        ctx.textBaseline = "middle";
                        ctx.fillText("menu", cx, cy - 72);

                        const drawPrev = (px, py) => {
                            ctx.fillRect(px - 6, py - 3.5, 1.5, 7);
                            ctx.beginPath();
                            ctx.moveTo(px - 4.5, py);
                            ctx.lineTo(px + 0.5, py - 3.5);
                            ctx.lineTo(px + 0.5, py + 3.5);
                            ctx.closePath();
                            ctx.fill();
                            ctx.beginPath();
                            ctx.moveTo(px + 0.5, py);
                            ctx.lineTo(px + 5.5, py - 3.5);
                            ctx.lineTo(px + 5.5, py + 3.5);
                            ctx.closePath();
                            ctx.fill();
                        };

                        const drawNext = (px, py) => {
                            ctx.beginPath();
                            ctx.moveTo(px - 5.5, py - 3.5);
                            ctx.lineTo(px - 0.5, py);
                            ctx.lineTo(px - 5.5, py + 3.5);
                            ctx.closePath();
                            ctx.fill();
                            ctx.beginPath();
                            ctx.moveTo(px - 0.5, py - 3.5);
                            ctx.lineTo(px + 4.5, py);
                            ctx.lineTo(px - 0.5, py + 3.5);
                            ctx.closePath();
                            ctx.fill();
                            ctx.fillRect(px + 4.5, py - 3.5, 1.5, 7);
                        };

                        const drawPlayPause = (px, py) => {
                            ctx.beginPath();
                            ctx.moveTo(px - 6, py - 3.5);
                            ctx.lineTo(px - 0.5, py);
                            ctx.lineTo(px - 6, py + 3.5);
                            ctx.closePath();
                            ctx.fill();
                            ctx.fillRect(px + 1.5, py - 3.5, 1.8, 7);
                            ctx.fillRect(px + 4.5, py - 3.5, 1.8, 7);
                        };

                        drawPrev(cx - 72, cy);
                        drawNext(cx + 72, cy);
                        drawPlayPause(cx, cy + 72);
                    }

                    Connections {
                        target: root
                        function onActiveButtonChanged() {
                            buttonRingCanvas.requestPaint();
                        }
                    }
                }

                Rectangle {
                    id: scrollRing
                    anchors.centerIn: parent
                    width: 118
                    height: 118
                    radius: width / 2
                    border.width: 1
                    border.color: "#cfd3d8"
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: "#f9fafb"
                        }
                        GradientStop {
                            position: 1.0
                            color: "#e9ebee"
                        }
                    }
                }

                Rectangle {
                    id: centerButton
                    anchors.centerIn: parent
                    width: 52
                    height: 52
                    radius: width / 2
                    border.width: 1
                    border.color: "#a7acb3"
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: root.activeButton === "center" ? "#d5d8de" : "#f2f3f5"
                        }
                        GradientStop {
                            position: 1.0
                            color: root.activeButton === "center" ? "#c3c7ce" : "#e3e5e9"
                        }
                    }
                }

                MouseArea {
                    id: wheelMouseArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor

                    function hitZone(x, y) {
                        const dx = x - width / 2;
                        const dy = y - height / 2;
                        const dist = Math.sqrt(dx * dx + dy * dy);
                        if (dist <= 26)
                            return "center";
                        if (dist < 60)
                            return "scroll";
                        if (dist <= 85) {
                            const deg = Math.atan2(dy, dx) * 180 / Math.PI;
                            if (deg >= -135 && deg < -45)
                                return "menu";
                            if (deg >= -45 && deg < 45)
                                return "next";
                            if (deg >= 45 && deg < 135)
                                return "play";
                            return "prev";
                        }
                        return "";
                    }

                    onPressed: mouse => {
                        const zone = hitZone(mouse.x, mouse.y);
                        if (zone === "scroll") {
                            const dx = mouse.x - width / 2;
                            const dy = mouse.y - height / 2;
                            root.lastWheelAngle = Math.atan2(dy, dx);
                        } else {
                            root.activeButton = zone;
                        }
                    }

                    onPositionChanged: mouse => {
                        if (!pressed || root.activeButton !== "")
                            return;
                        const dx = mouse.x - width / 2;
                        const dy = mouse.y - height / 2;
                        const dist = Math.sqrt(dx * dx + dy * dy);
                        if (dist >= 22 && dist <= 72) {
                            const angle = Math.atan2(dy, dx);
                            let delta = angle - root.lastWheelAngle;
                            if (delta > Math.PI)
                                delta -= Math.PI * 2;
                            else if (delta < -Math.PI)
                                delta += Math.PI * 2;
                            root.lastWheelAngle = angle;
                            if (Math.abs(delta) > 0.02)
                                root.seekToRatio(root.progress + delta / (Math.PI * 6));
                        }
                    }

                    onReleased: mouse => {
                        const pressedZone = root.activeButton;
                        root.activeButton = "";
                        if (pressedZone && pressedZone === hitZone(mouse.x, mouse.y))
                            root.triggerButton(pressedZone);
                    }

                    onCanceled: root.activeButton = ""

                    onWheel: wheel => {
                        const step = wheel.angleDelta.y > 0 ? 0.02 : -0.02;
                        root.seekToRatio(root.progress + step);
                    }
                }
            }
        }
    }
}

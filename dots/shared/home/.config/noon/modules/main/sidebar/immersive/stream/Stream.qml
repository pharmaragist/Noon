import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Noon.Utils
import qs.services
import qs.common
import qs.common.widgets

ImmersiveScreen {
    id: root
    colors: Colors

    property var activeItem: null
    property var activeStream: null
    property string activeTitle: ""
    property string searchQuery: ""
    property bool gridMode: false
    property bool ytMode: false
    property string qualityMode: "1080"

    readonly property var qualityModes: [
        {
            label: "360p",
            val: "360",
            bitrate: "600000"
        },
        {
            label: "720p",
            val: "720",
            bitrate: "2500000"
        },
        {
            label: "1080p",
            val: "1080",
            bitrate: "6000000"
        },
        {
            label: "Max",
            val: "best",
            bitrate: "max"
        }
    ]

    function openDetail(item) {
        if (!item)
            return;
        activeItem = item;
        activeTitle = item.name || "";
        StreamService.loadMeta(item.type, item.id);
        if (item.type === "movie") {
            StreamService.loadStreams("movie", item.id);
            StreamService.loadSubtitles("movie", item.id);
        }
        mainStack.replace(null, detailPage);
    }

    function openPlayer(streamObj, titleText) {
        if (!streamObj?.url)
            return;
        activeStream = streamObj;
        activeTitle = titleText || activeItem?.name || "";
        mainStack.replace(null, playerPage);
    }

    function openYt(item) {
        if (!item?.url)
            return;
        activeItem = item;
        activeStream = {
            url: item.url,
            headers: null
        };
        activeTitle = item.name || "";
        mainStack.replace(null, playerPage);
    }

    BlurredImage {
        z: 0
        anchors.fill: parent
        blur: true
        tintColor: Qt.darker(root.colors.colShadow, 2.45)
        tintLevel: 0.65
        source: root.activeItem?.background || root.activeItem?.poster || StreamService.homeFeeds[0]?.items[0]?.background || StreamService.homeFeeds[0]?.items[0]?.poster || ""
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

    StyledStackView {
        id: mainStack
        z: 2
        anchors.fill: parent
        clip: true
        initialItem: browsePage

        Component {
            id: browsePage

            Item {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 50
                    anchors.leftMargin: 100
                    anchors.rightMargin: 100
                    spacing: Padding.large

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: false
                        Layout.preferredHeight: 64
                        Layout.maximumHeight: 64
                        spacing: Padding.large

                        StyledText {
                            Layout.alignment: Qt.AlignVCenter
                            text: root.ytMode ? "YouTube" : "Cinema"
                            font: Fonts.request("banner", 50)
                            color: root.colors.colOnSurfaceVariant
                        }

                        Spacer {}

                        ButtonGroup {
                            Layout.alignment: Qt.AlignVCenter
                            color: root.colors.colLayer2
                            spacing: Padding.verysmall
                            padding: 6

                            NavButton {
                                materialIcon: "home"
                                toggled: !root.gridMode && !root.ytMode
                                releaseAction: () => {
                                    root.ytMode = false;
                                    root.gridMode = false;
                                    searchInput.text = "";
                                }
                            }

                            NavButton {
                                materialIcon: "movie"
                                toggled: !root.ytMode && root.gridMode && StreamService.activeType === "movie"
                                releaseAction: () => {
                                    root.ytMode = false;
                                    root.gridMode = true;
                                    StreamService.loadCatalog("movie", "top", StreamService.activeGenre);
                                }
                            }

                            NavButton {
                                materialIcon: "tv"
                                toggled: !root.ytMode && root.gridMode && StreamService.activeType === "series"
                                releaseAction: () => {
                                    root.ytMode = false;
                                    root.gridMode = true;
                                    StreamService.loadCatalog("series", "top", StreamService.activeGenre);
                                }
                            }

                            NavButton {
                                materialIcon: "smart_display"
                                toggled: root.ytMode
                                releaseAction: () => {
                                    root.ytMode = true;
                                    root.gridMode = false;
                                    if (StreamService.ytItems.length === 0)
                                        StreamService.searchYt("lofi beats");
                                }
                            }
                        }

                        StyledRect {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 320
                            implicitHeight: 52
                            radius: Rounding.full
                            color: root.colors.colLayer2

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Padding.large
                                anchors.rightMargin: Padding.large
                                spacing: Padding.small

                                Symbol {
                                    text: "search"
                                    font.pixelSize: 20
                                    color: root.colors.colSubtext
                                }

                                TextInput {
                                    id: searchInput
                                    Layout.fillWidth: true
                                    color: root.colors.colOnLayer2
                                    font: Fonts.request("main", 15)
                                    verticalAlignment: TextInput.AlignVCenter
                                    clip: true

                                    StyledText {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        text: root.ytMode ? "Search YouTube..." : "Search movies & series..."
                                        color: root.colors.colSubtext
                                        font: parent.font
                                        visible: !searchInput.text && !searchInput.activeFocus
                                    }

                                    Timer {
                                        id: searchDebounce
                                        interval: 300
                                        onTriggered: {
                                            const q = searchInput.text.trim();
                                            root.searchQuery = q;
                                            if (root.ytMode) {
                                                if (q.length > 0)
                                                    StreamService.searchYt(q);
                                            } else if (q.length > 0) {
                                                root.gridMode = true;
                                                StreamService.search(q, "all");
                                            } else if (root.gridMode) {
                                                StreamService.loadCatalog(StreamService.activeType, "top", StreamService.activeGenre);
                                            }
                                        }
                                    }

                                    onTextChanged: searchDebounce.restart()
                                }
                            }
                        }
                    }

                    ListView {
                        visible: !root.ytMode && root.gridMode && root.searchQuery.length === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: false
                        Layout.preferredHeight: 40
                        Layout.maximumHeight: 40
                        orientation: ListView.Horizontal
                        spacing: Padding.small
                        clip: true
                        model: StreamService.genres

                        delegate: StyledRect {
                            required property string modelData
                            readonly property bool selected: (StreamService.activeGenre || "All") === modelData

                            height: 38
                            implicitWidth: genreLabel.implicitWidth + Padding.huge
                            radius: Rounding.full
                            color: selected ? root.colors.colPrimary : root.colors.colLayer2

                            Behavior on color {
                                Anim {}
                            }

                            StyledText {
                                id: genreLabel
                                anchors.centerIn: parent
                                text: modelData
                                font: Fonts.request("main", 13, {
                                    weight: selected ? Font.Bold : Font.Medium
                                })
                                color: selected ? root.colors.colOnPrimary : root.colors.colOnLayer2
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: StreamService.loadCatalog(StreamService.activeType, "top", modelData === "All" ? "" : modelData)
                            }
                        }
                    }

                    ListView {
                        id: homeFeedList
                        visible: !root.ytMode && !root.gridMode
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: Padding.huge
                        model: StreamService.homeFeeds

                        header: Item {
                            readonly property var hero: StreamService.homeFeeds[0]?.items[0] ?? null
                            visible: hero !== null
                            width: homeFeedList.width
                            height: hero ? 260 : 0

                            StyledRect {
                                anchors.fill: parent
                                anchors.bottomMargin: Padding.large
                                radius: Rounding.veryhuge
                                clip: true
                                color: root.colors.colLayer2

                                Image {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    source: parent.parent.hero?.background || parent.parent.hero?.poster || ""
                                    opacity: 0.42
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: Padding.huge
                                    spacing: Padding.huge

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: Padding.small

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: parent.parent.parent.parent.hero?.name || ""
                                            font: Fonts.request("title", 34, {
                                                weight: Font.Bold
                                            })
                                            color: root.colors.colOnSurfaceVariant
                                            elide: Text.ElideRight
                                            truncate: true
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: parent.parent.parent.parent.hero?.description || ""
                                            font: Fonts.request("main", 14)
                                            color: root.colors.colSubtext
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }
                                    }

                                    GroupButtonWithIcon {
                                        baseSize: 60
                                        baseWidth: 84
                                        layerNumber: 3
                                        toggled: true
                                        colors: root.colors
                                        buttonRadius: Rounding.veryhuge
                                        buttonRadiusPressed: Rounding.large
                                        materialIcon: "play_arrow"
                                        materialIconFill: 1
                                        iconSize: 30
                                        releaseAction: () => root.openDetail(parent.parent.parent.hero)
                                    }
                                }
                            }
                        }

                        delegate: ColumnLayout {
                            required property var modelData
                            width: ListView.view.width
                            spacing: Padding.normal

                            StyledText {
                                text: modelData.title
                                font: Fonts.request("title", 22, {
                                    weight: Font.Bold
                                })
                                color: root.colors.colOnSurfaceVariant
                            }

                            ListView {
                                Layout.fillWidth: true
                                implicitHeight: 275
                                orientation: ListView.Horizontal
                                spacing: Padding.large
                                clip: true
                                cacheBuffer: 600
                                model: modelData.items

                                delegate: PosterCard {
                                    itemData: modelData
                                    width: 156
                                    height: 270
                                }
                            }
                        }
                    }

                    GridView {
                        id: cinemaGrid
                        visible: !root.ytMode && root.gridMode
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cacheBuffer: 400
                        cellWidth: Math.floor(width / Math.max(4, Math.floor(width / 180)))
                        cellHeight: Math.round(cellWidth * 1.5)
                        model: StreamService.catalogItems

                        onContentYChanged: {
                            if (visible && root.searchQuery.length === 0 && contentHeight > height && contentY + height >= contentHeight - 360)
                                StreamService.loadMore();
                        }

                        delegate: Item {
                            required property var modelData
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            PosterCard {
                                anchors.fill: parent
                                anchors.margins: 10
                                itemData: modelData
                            }
                        }
                    }

                    GridView {
                        id: ytGrid
                        visible: root.ytMode
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cacheBuffer: 400
                        cellWidth: Math.floor(width / Math.max(3, Math.floor(width / 320)))
                        cellHeight: Math.round(cellWidth * 0.72)
                        model: StreamService.ytItems

                        onContentYChanged: {
                            if (visible && contentHeight > height && contentY + height >= contentHeight - 360)
                                StreamService.loadMoreYt();
                        }

                        delegate: Item {
                            id: ytCard
                            required property var modelData
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight

                            scale: ytMouse.containsMouse ? 1.03 : 1.0
                            Behavior on scale {
                                Anim {}
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: Padding.small

                                StyledRect {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Rounding.veryhuge
                                    clip: true
                                    color: root.colors.colLayer2

                                    Image {
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        sourceSize: Qt.size(480, 270)
                                        source: ytCard.modelData?.poster || ""
                                    }

                                    StyledRect {
                                        visible: (ytCard.modelData?.duration ?? 0) > 0
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: Padding.small
                                        implicitWidth: durText.implicitWidth + Padding.normal
                                        implicitHeight: 24
                                        radius: Rounding.full
                                        color: root.colors.colLayer1
                                        opacity: 0.9

                                        StyledText {
                                            id: durText
                                            anchors.centerIn: parent
                                            text: this.methods.friendlyTimeForSeconds(ytCard.modelData?.duration ?? 0)
                                            font: Fonts.request("main", 12, {
                                                weight: Font.Bold
                                            })
                                            color: root.colors.colOnLayer1
                                        }
                                    }
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: ytCard.modelData?.name || ""
                                    font: Fonts.request("main", 14, {
                                        weight: Font.DemiBold
                                    })
                                    color: root.colors.colOnLayer2
                                    elide: Text.ElideRight
                                    truncate: true
                                    maximumLineCount: 1
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text.length > 0
                                    text: ytCard.modelData?.channel || ""
                                    font: Fonts.request("main", 12)
                                    color: root.colors.colSubtext
                                    elide: Text.ElideRight
                                    truncate: true
                                    maximumLineCount: 1
                                }
                            }

                            MouseArea {
                                id: ytMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.activeItem = ytCard.modelData
                                onClicked: root.openYt(ytCard.modelData)
                            }
                        }
                    }
                }
            }
        }

        Component {
            id: detailPage

            Item {
                readonly property var meta: StreamService.currentMeta ?? root.activeItem

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 50
                    anchors.leftMargin: 100
                    anchors.rightMargin: 100
                    spacing: Padding.huge

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: false
                        Layout.preferredHeight: 60
                        Layout.maximumHeight: 60
                        spacing: Padding.large

                        GroupButtonWithIcon {
                            baseSize: 48
                            baseWidth: 48
                            layerNumber: 3
                            colors: root.colors
                            buttonRadius: Rounding.full
                            buttonRadiusPressed: Rounding.large
                            materialIcon: "arrow_back"
                            releaseAction: () => mainStack.replace(null, browsePage)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: meta?.name || ""
                            font: Fonts.request("title", 34, {
                                weight: Font.Bold
                            })
                            color: root.colors.colOnSurfaceVariant
                            elide: Text.ElideRight
                            truncate: true
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Padding.silly

                        ColumnLayout {
                            Layout.preferredWidth: 280
                            Layout.fillHeight: true
                            spacing: Padding.large

                            Item {
                                implicitWidth: 280
                                implicitHeight: 420

                                StyledRectangularShadow {
                                    target: detailPoster
                                    color: root.colors.colShadow
                                    blur: 40
                                }

                                StyledRect {
                                    id: detailPoster
                                    anchors.fill: parent
                                    radius: Rounding.veryhuge
                                    clip: true
                                    color: root.colors.colLayer2

                                    Image {
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        source: meta?.poster || ""
                                    }
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: [meta?.releaseInfo, meta?.imdbRating ? `★ ${meta.imdbRating}` : ""].filter(Boolean).join("  •  ")
                                font: Fonts.request("main", 14, {
                                    weight: Font.DemiBold
                                })
                                color: root.colors.colPrimary
                            }

                            StyledText {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                text: meta?.description || ""
                                font: Fonts.request("main", 14)
                                color: root.colors.colSubtext
                                wrapMode: Text.WordWrap
                                elide: Text.ElideRight
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Padding.huge

                            ColumnLayout {
                                visible: (meta?.videos?.length ?? 0) > 0
                                Layout.fillWidth: true
                                Layout.fillHeight: StreamService.streams.length === 0
                                Layout.preferredHeight: StreamService.streams.length > 0 ? 250 : 420
                                spacing: Padding.normal

                                StyledText {
                                    text: "Episodes"
                                    font: Fonts.request("title", 20, {
                                        weight: Font.Bold
                                    })
                                    color: root.colors.colOnSurfaceVariant
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    spacing: 6
                                    model: meta?.videos ?? []

                                    delegate: Item {
                                        id: epRow
                                        required property var modelData
                                        width: ListView.view.width
                                        height: 54

                                        StyledRect {
                                            anchors.fill: parent
                                            radius: Rounding.large
                                            color: root.colors.colLayer2Hover
                                            opacity: epMouse.containsMouse ? 0.65 : 0.25

                                            Behavior on opacity {
                                                Anim {}
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Padding.large
                                            anchors.rightMargin: Padding.large
                                            spacing: Padding.normal

                                            StyledText {
                                                text: `S${epRow.modelData.season ?? 1}E${epRow.modelData.episode ?? 1}`
                                                font: Fonts.request("main", 14, {
                                                    weight: Font.Bold
                                                })
                                                color: root.colors.colPrimary
                                            }

                                            StyledText {
                                                Layout.fillWidth: true
                                                text: epRow.modelData.title || epRow.modelData.name || "Episode"
                                                font: Fonts.request("main", 15)
                                                color: root.colors.colOnLayer2
                                                elide: Text.ElideRight
                                                truncate: true
                                            }
                                        }

                                        MouseArea {
                                            id: epMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.activeTitle = `${meta?.name} — S${epRow.modelData.season}E${epRow.modelData.episode}`;
                                                StreamService.loadStreams("series", epRow.modelData.id);
                                                StreamService.loadSubtitles("series", epRow.modelData.id);
                                            }
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: Padding.normal

                                StyledText {
                                    text: StreamService.loadingStreams ? "Finding streams..." : "Streams"
                                    font: Fonts.request("title", 20, {
                                        weight: Font.Bold
                                    })
                                    color: root.colors.colOnSurfaceVariant
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    spacing: 8
                                    model: StreamService.streams

                                    delegate: Item {
                                        id: streamRow
                                        required property var modelData
                                        width: ListView.view.width
                                        height: 68

                                        StyledRect {
                                            anchors.fill: parent
                                            radius: Rounding.large
                                            color: streamMouse.containsMouse ? root.colors.colPrimaryContainer : root.colors.colLayer2
                                            opacity: streamMouse.containsMouse ? 0.8 : 0.45

                                            Behavior on opacity {
                                                Anim {}
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Padding.large
                                            anchors.rightMargin: Padding.large
                                            spacing: Padding.normal

                                            Symbol {
                                                text: streamRow.modelData.url ? "play_circle" : "hub"
                                                fill: 1
                                                font.pixelSize: 26
                                                color: root.colors.colPrimary
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 2

                                                StyledText {
                                                    Layout.fillWidth: true
                                                    text: streamRow.modelData.name
                                                    font: Fonts.request("title", 16, {
                                                        weight: Font.Bold
                                                    })
                                                    color: root.colors.colOnLayer2
                                                    elide: Text.ElideRight
                                                    truncate: true
                                                }

                                                StyledText {
                                                    Layout.fillWidth: true
                                                    visible: text.length > 0
                                                    text: streamRow.modelData.title
                                                    font: Fonts.request("main", 13)
                                                    color: root.colors.colSubtext
                                                    elide: Text.ElideRight
                                                    truncate: true
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: streamMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.openPlayer(streamRow.modelData, root.activeTitle)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Component {
            id: playerPage

            Item {
                id: playerRoot
                property bool osdVisible: true

                function bumpOsd() {
                    osdVisible = true;
                    osdTimer.restart();
                }

                function applyQuality(modeObj) {
                    if (root.qualityMode === modeObj.val)
                        return;
                    const resumePos = videoPlayer.position;
                    root.qualityMode = modeObj.val;
                    if (root.activeStream?.url) {
                        videoPlayer.load(root.activeStream.url);
                        if (resumePos > 1)
                            Qt.callLater(() => videoPlayer.seek(resumePos));
                    }
                }

                Timer {
                    id: osdTimer
                    interval: 3000
                    running: videoPlayer.playing
                    onTriggered: playerRoot.osdVisible = false
                }

                Rectangle {
                    anchors.fill: parent
                    color: "black"
                }

                MpvPlayer {
                    id: videoPlayer
                    anchors.fill: parent
                    autoplay: true
                    mute: false
                    framerate: 0
                    source: root.activeStream?.url ?? ""
                    mpvProps: {
                        const qObj = root.qualityModes.find(q => q.val === root.qualityMode) ?? root.qualityModes[2];
                        const ytdlFmt = qObj.val === "best" ? "bestvideo+bestaudio/best" : `bestvideo[height<=${qObj.val}]+bestaudio/best[height<=${qObj.val}]`;

                        const props = {
                            "ytdl": "yes",
                            "ytdl-format": ytdlFmt,
                            "hls-bitrate": qObj.bitrate,
                            "hwdec": "auto-safe",
                            "cache": "yes",
                            "demuxer-max-bytes": "80MiB",
                            "demuxer-readahead-secs": "20",
                            "hr-seek": "no"
                        };
                        if (root.activeStream?.headers) {
                            props["http-header-fields"] = Object.entries(root.activeStream.headers).map(([k, v]) => `${k}: ${v}`).join(",");
                        }
                        return props;
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: playerRoot.bumpOsd()
                    onClicked: playerRoot.bumpOsd()
                    onDoubleClicked: videoPlayer.togglePlayback()
                }

                Item {
                    anchors.fill: parent
                    opacity: playerRoot.osdVisible ? 1 : 0
                    visible: opacity > 0

                    Behavior on opacity {
                        Anim {}
                    }

                    StyledRect {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 36
                        implicitHeight: 68
                        radius: Rounding.full
                        color: root.colors.colLayer1
                        opacity: 0.9

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Padding.normal
                            anchors.rightMargin: Padding.large
                            spacing: Padding.normal

                            GroupButtonWithIcon {
                                baseSize: 48
                                baseWidth: 48
                                layerNumber: 3
                                colors: root.colors
                                buttonRadius: Rounding.full
                                buttonRadiusPressed: Rounding.large
                                materialIcon: "arrow_back"
                                releaseAction: () => {
                                    videoPlayer.stop();
                                    root.activeStream = null;
                                    mainStack.replace(null, root.activeItem?.type === "yt" ? browsePage : detailPage);
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: root.activeTitle
                                font: Fonts.request("title", 22, {
                                    weight: Font.Bold
                                })
                                color: root.colors.colOnLayer1
                                elide: Text.ElideRight
                                truncate: true
                            }
                        }
                    }

                    StyledRect {
                        id: osdBar
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 36
                        implicitHeight: osdCol.implicitHeight + Padding.large * 2
                        radius: Rounding.veryhuge
                        color: root.colors.colLayer1
                        opacity: 0.92

                        ColumnLayout {
                            id: osdCol
                            anchors.fill: parent
                            anchors.margins: Padding.large
                            spacing: Padding.normal

                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 52

                                StyledProgressBar {
                                    id: videoProgress
                                    anchors.left: parent.left
                                    anchors.right: parent.right

                                    property bool scrubbing: false
                                    property real scrubRatio: 0

                                    value: scrubbing ? scrubRatio : (videoPlayer.duration > 0 ? Math.max(0, Math.min(1, videoPlayer.position / videoPlayer.duration)) : 0)
                                    highlightColor: root.colors.colPrimary
                                    trackColor: root.colors.colSecondaryContainerHover
                                    highlightHeight: 34
                                    showDot: true
                                    valueBarHeight: 12
                                    valueBarGap: 10
                                    wavelength: 40

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        enabled: videoPlayer.duration > 0
                                        onPressed: mouse => {
                                            videoProgress.scrubbing = true;
                                            videoProgress.scrubRatio = Math.max(0, Math.min(1, mouse.x / width));
                                        }
                                        onPositionChanged: mouse => {
                                            if (pressed)
                                                videoProgress.scrubRatio = Math.max(0, Math.min(1, mouse.x / width));
                                        }
                                        onReleased: {
                                            videoPlayer.seek(videoProgress.scrubRatio * videoPlayer.duration);
                                            videoProgress.scrubbing = false;
                                        }
                                        onCanceled: videoProgress.scrubbing = false
                                    }
                                }

                                RowLayout {
                                    anchors.left: videoProgress.left
                                    anchors.right: videoProgress.right
                                    anchors.top: videoProgress.bottom
                                    anchors.topMargin: Padding.normal

                                    StyledText {
                                        text: this.methods.friendlyTimeForSeconds(videoPlayer.position)
                                        color: root.colors.colSecondary
                                        font: Fonts.request("main", 14)
                                    }

                                    Spacer {}

                                    StyledText {
                                        text: this.methods.friendlyTimeForSeconds(videoPlayer.duration)
                                        color: root.colors.colSecondary
                                        font: Fonts.request("main", 14)
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Padding.normal

                                StyledRect {
                                    implicitWidth: qualRow.implicitWidth + Padding.small * 2
                                    implicitHeight: 44
                                    radius: Rounding.full
                                    color: root.colors.colLayer2

                                    RowLayout {
                                        id: qualRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Repeater {
                                            model: root.qualityModes

                                            delegate: StyledRect {
                                                required property var modelData
                                                readonly property bool active: root.qualityMode === modelData.val

                                                height: 34
                                                implicitWidth: qText.implicitWidth + Padding.normal * 1.4
                                                radius: Rounding.full
                                                color: active ? root.colors.colPrimary : "transparent"

                                                StyledText {
                                                    id: qText
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    font: Fonts.request("main", 12, {
                                                        weight: active ? Font.Bold : Font.Medium
                                                    })
                                                    color: active ? root.colors.colOnPrimary : root.colors.colOnLayer2
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: playerRoot.applyQuality(modelData)
                                                }
                                            }
                                        }
                                    }
                                }

                                Spacer {}

                                ButtonGroup {
                                    spacing: Padding.normal

                                    GroupButtonWithIcon {
                                        baseSize: 60
                                        baseWidth: 72
                                        layerNumber: 3
                                        colors: root.colors
                                        buttonRadius: Rounding.silly
                                        buttonRadiusPressed: Rounding.large
                                        materialIcon: "replay_10"
                                        iconSize: 26
                                        releaseAction: () => videoPlayer.seekRelative(-10)
                                    }

                                    GroupButtonWithIcon {
                                        baseSize: 64
                                        baseWidth: 88
                                        clickedWidth: 140
                                        layerNumber: 3
                                        colors: root.colors
                                        toggled: true
                                        buttonRadius: Rounding.huge
                                        buttonRadiusPressed: Rounding.silly
                                        materialIcon: videoPlayer.playing ? "pause" : "play_arrow"
                                        materialIconFill: 1
                                        iconSize: 30
                                        releaseAction: () => videoPlayer.togglePlayback()
                                    }

                                    GroupButtonWithIcon {
                                        baseSize: 60
                                        baseWidth: 72
                                        layerNumber: 3
                                        colors: root.colors
                                        buttonRadius: Rounding.silly
                                        buttonRadiusPressed: Rounding.large
                                        materialIcon: "forward_10"
                                        iconSize: 26
                                        releaseAction: () => videoPlayer.seekRelative(10)
                                    }
                                }

                                Spacer {}

                                GroupButtonWithIcon {
                                    baseSize: 50
                                    baseWidth: 56
                                    layerNumber: 4
                                    colors: root.colors
                                    buttonRadius: Rounding.huge
                                    buttonRadiusPressed: Rounding.veryhuge
                                    materialIcon: videoPlayer.mute ? "volume_off" : "volume_up"
                                    toggled: videoPlayer.mute
                                    releaseAction: () => videoPlayer.mute = !videoPlayer.mute
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component NavButton: GroupButtonWithIcon {
        id: navBtn
        baseSize: 44
        baseWidth: 52
        layerNumber: 3
        colors: root.colors
        Layout.fillWidth: false
        Layout.fillHeight: false

        buttonRadius: Rounding.full
        buttonRadiusPressed: Rounding.large
        symbol {
            fill: navBtn.toggled ? 1 : 0
            iconSize: 20
        }
    }

    component PosterCard: Item {
        id: card
        property var itemData

        scale: cardMouse.containsMouse ? 1.04 : 1.0
        Behavior on scale {
            Anim {}
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: Padding.small

            StyledRect {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Rounding.veryhuge
                clip: true
                color: root.colors.colLayer2

                Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(260, 390)
                    source: card.itemData?.poster || ""
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: card.itemData?.name || ""
                font: Fonts.request("main", 14, {
                    weight: Font.Medium
                })
                color: root.colors.colOnLayer2
                elide: Text.ElideRight
                truncate: true
                maximumLineCount: 1
            }
        }

        MouseArea {
            id: cardMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.activeItem = card.itemData
            onClicked: root.openDetail(card.itemData)
        }
    }
}

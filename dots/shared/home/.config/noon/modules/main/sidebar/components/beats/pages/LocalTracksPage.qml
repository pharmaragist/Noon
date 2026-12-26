import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services
import "../"

Item {
    id: root

    property bool expanded
    property string debouncedQuery: ""
    property bool foldersOpen: false
    readonly property var colors: MediaPlayerService?.colors ?? Colors

    Timer {
        id: debounceTimer
        interval: 200
        onTriggered: root.debouncedQuery = toolbar.text
    }

    Connections {
        target: toolbar.inputArea
        function onTextChanged() {
            debounceTimer.restart();
        }
    }

    ScriptModel {
        id: filteredModel
        values: {
            const query = root.debouncedQuery.trim().toLowerCase();
            const shuffleEnabled = Boolean(Mem.states?.services?.beats?.shuffleTracks);
            const all = BeatsService.library || [];
            const startsMatches = [];
            const includesMatches = [];

            for (let i = 0; i < all.length; i++) {
                const t = all[i];
                if (!t || (!t.title && !t.file))
                    continue;

                if (query.length === 0) {
                    startsMatches.push(t);
                    continue;
                }

                const title = (t.title || "").toLowerCase();
                const artist = (t.artist || "").toLowerCase();

                if (title.startsWith(query) || artist.startsWith(query))
                    startsMatches.push(t);
                else if (title.includes(query) || artist.includes(query))
                    includesMatches.push(t);
            }

            if (query.length === 0 && shuffleEnabled) {
                for (let i = startsMatches.length - 1; i > 0; i--) {
                    const j = Math.floor(Math.random() * (i + 1));
                    const tmp = startsMatches[i];
                    startsMatches[i] = startsMatches[j];
                    startsMatches[j] = tmp;
                }
                return startsMatches;
            }

            return startsMatches.concat(includesMatches);
        }
    }

    function playFrom(track) {
        const files = (filteredModel.values || []).map(t => t?.file).filter(Boolean);
        const at = Math.max(0, files.indexOf(track?.file));
        BeatsService.playFiles(files.slice(at).concat(files.slice(0, at)));
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Padding.verylarge
        spacing: Padding.verylarge

        TracksToolbar {
            id: toolbar
            Layout.fillWidth: true
            colors: root.colors
            placeholderText: "Search library"
            drawerOpen: root.foldersOpen
            drawerHeight: 40
            actions: [
                {
                    icon: "shuffle",
                    toggled: Boolean(Mem.states?.services?.beats?.shuffleTracks),
                    action: () => Mem.states.services.beats.shuffleTracks = !Mem.states.services.beats.shuffleTracks
                },
                {
                    icon: "refresh",
                    toggled: false,
                    action: () => BeatsService.fetchLibrary()
                },
                {
                    icon: "folder",
                    toggled: root.foldersOpen,
                    action: () => root.foldersOpen = !root.foldersOpen
                }
            ]

            RowLayout {
                anchors.fill: parent
                spacing: Padding.normal

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ListView {
                        id: foldersList
                        anchors.fill: parent
                        orientation: Qt.Horizontal
                        spacing: Padding.small
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: Mem.options.beats.folders

                        delegate: Rectangle {
                            id: folderChip
                            required property string modelData
                            readonly property bool active: modelData === Mem.options.beats.directory

                            anchors.verticalCenter: parent?.verticalCenter
                            implicitWidth: chipRow.implicitWidth + Padding.massive
                            implicitHeight: 36
                            radius: active ? Rounding.full : Rounding.large
                            color: active
                                ? root.colors.colPrimaryContainer
                                : chipArea.containsMouse ? root.colors.colLayer2Hover : root.colors.colLayer2
                            scale: chipArea.pressed ? 0.95 : 1

                            Behavior on radius {
                                SAnim {}
                            }

                            Behavior on color {
                                CAnim {}
                            }

                            Behavior on scale {
                                SAnim {}
                            }

                            RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: Padding.small

                                Symbol {
                                    text: folderChip.active ? "folder_open" : "folder"
                                    font.pixelSize: 16
                                    color: folderChip.active ? root.colors.colOnPrimaryContainer : root.colors.colOnLayer2
                                }

                                StyledText {
                                    text: Paths.methods.folderNameForPath(folderChip.modelData)
                                    truncate: true
                                    Layout.maximumWidth: 160
                                    font.pixelSize: Fonts.sizes.small
                                    color: folderChip.active ? root.colors.colOnPrimaryContainer : root.colors.colOnLayer2
                                }
                            }

                            MouseArea {
                                id: chipArea
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: event => {
                                    if (event.button === Qt.RightButton)
                                        Mem.options.beats.folders = Mem.options.beats.folders.filter(path => path !== folderChip.modelData);
                                    else
                                        BeatsService.switchToFolder(folderChip.modelData);
                                }
                            }
                        }
                    }

                    ScrollEdgeFade {
                        target: foldersList
                        vertical: false
                        fadeSize: 24
                        color: root.colors.colLayer0
                        anchors.margins: 0
                    }
                }

                Rectangle {
                    implicitWidth: 36
                    implicitHeight: 36
                    radius: Rounding.large
                    color: addArea.containsMouse ? root.colors.colPrimaryHover : root.colors.colPrimaryContainer
                    scale: addArea.pressed ? 0.92 : 1

                    Behavior on color {
                        CAnim {}
                    }

                    Behavior on scale {
                        SAnim {}
                    }

                    Symbol {
                        anchors.centerIn: parent
                        text: "add"
                        font.pixelSize: 20
                        color: addArea.containsMouse ? root.colors.colOnPrimary : root.colors.colOnPrimaryContainer
                    }

                    MouseArea {
                        id: addArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: BeatsService.addNewFolder()
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            GridView {
                id: grid
                property string activeDrawerKey: ""
                readonly property int columns: root.expanded ? 4 : 2
                readonly property string libPath: (Mem.options.beats?.directory ?? "") + "/"

                clip: true
                anchors.fill: parent
                reuseItems: true
                cacheBuffer: 160
                model: filteredModel
                cellWidth: width / columns
                cellHeight: cellWidth

                delegate: Item {
                    required property int index
                    required property var modelData
                    readonly property string trackPath: modelData?.file ? (grid.libPath + modelData.file) : ""

                    width: grid.cellWidth
                    height: grid.cellHeight

                    TrackItem {
                        anchors.fill: parent
                        anchors.margins: Padding.small
                        colors: root.colors
                        itemKey: trackPath
                        activeDrawerKey: grid.activeDrawerKey
                        title: modelData?.title ?? ""
                        artist: modelData?.artist ?? ""
                        coverArt: modelData?.cover ? (grid.libPath + modelData.cover) : ""
                        clickAction: () => {
                            if (modelData)
                                root.playFrom(modelData);
                        }
                        leftAction: () => {
                            if (trackPath)
                                Qt.openUrlExternally("file://" + trackPath.substring(0, trackPath.lastIndexOf('/')));
                        }
                        rightAction: () => {
                            if (trackPath)
                                NoonUtils.trash(trackPath);
                        }
                        onRequestDrawerOpen: grid.activeDrawerKey = itemKey
                        onRequestDrawerClose: if (grid.activeDrawerKey === itemKey)
                            grid.activeDrawerKey = ""
                    }
                }
            }

            ScrollEdgeFade {
                target: grid
                vertical: true
                color: root.colors.colLayer0
                anchors.margins: 0
            }

            ColumnLayout {
                visible: filteredModel.values.length === 0
                anchors.centerIn: parent
                spacing: Padding.small

                Symbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.debouncedQuery.length > 0 ? "search_off" : "library_music"
                    font.pixelSize: 36
                    color: root.colors.colOnLayer0
                    opacity: 0.45
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.debouncedQuery.length > 0 ? "No matching tracks" : "No local tracks"
                    font: Fonts.request("title", Fonts.sizes.normal)
                    color: root.colors.colOnLayer0
                    opacity: 0.7
                }
            }
        }
    }
}

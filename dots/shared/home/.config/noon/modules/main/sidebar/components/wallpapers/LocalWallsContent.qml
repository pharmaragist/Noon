import QtQuick
import Quickshell
import qs.common
import qs.common.functions
import qs.common.widgets
import qs.services

SidebarItemContainer {
    id: root

    property Item container
    property bool dynamic: true
    property int _layoutWidth: width

    readonly property int _spacing: Padding.small
    readonly property int _columns: Math.max(1, Math.floor((_layoutWidth + _spacing) / (240 + _spacing)))
    readonly property int _cellWidth: (_layoutWidth - (_columns - 1) * _spacing) / _columns
    readonly property int _cellHeight: (_cellWidth - _spacing * 2) * 9 / 16 + _spacing * 2

    function apply(index) {
        const url = filteredModel.values[index]?.fileUrl;
        if (!url)
            return false;
        WallpaperService.applyWallpaper(url);
        gridView.currentIndex = index;
        return true;
    }

    onWidthChanged: layoutDebounce.restart()
    onContentFocusRequested: gridView.forceActiveFocus()

    Timer {
        id: layoutDebounce
        interval: root.dynamic ? 80 : Animations.durations.normal + 80
        onTriggered: root._layoutWidth = root.width
    }

    ScriptModel {
        id: filteredModel

        values: {
            WallpaperService.wallpaperRevision;
            const model = WallpaperService.wallpaperModel;
            const items = [];
            for (let i = 0; i < (model?.count ?? 0); i++) {
                const fileUrl = model.get(i, "fileUrl");
                if (!fileUrl)
                    continue;
                items.push({
                    fileUrl: fileUrl,
                    thumb: WallpaperService.getThumbnailPath(fileUrl),
                    fileName: Paths.methods.getEscapedFileName(fileUrl)
                });
            }
            const query = root._debouncedQuery;
            if (!query)
                return items;
            return Fuzzy.go(query, items, {
                key: 'fileName',
                threshold: -10000,
                limit: 20
            }).map(r => r.obj);
        }
    }

    ScrollEdgeFade {
        target: gridView
    }

    StyledGridView {
        id: gridView
        property string activeDrawerUrl: ""
        anchors.fill: parent
        cellWidth: root._cellWidth
        cellHeight: root._cellHeight
        boundsBehavior: Flickable.StopAtBounds
        model: filteredModel

        function step(delta) {
            const next = currentIndex + delta;
            if (next >= 0 && next < count)
                currentIndex = next;
        }

        delegate: Item {
            required property int index
            required property var modelData

            width: gridView.cellWidth
            height: gridView.cellHeight

            WallpaperItem {
                id: wallpaperItem
                anchors.fill: parent
                anchors.margins: isKeyboardSelected ? 3 * root._spacing : root._spacing
                fileData: modelData
                isKeyboardSelected: gridView.currentIndex === index
                isCurrentWallpaper: modelData.fileUrl.toString() === WallpaperService.currentWallpaper
                activeDeleteUrl: gridView.activeDrawerUrl
                onRequestDeleteOpen: gridView.activeDrawerUrl = fileUrl
                onRequestDeleteClose: if (gridView.activeDrawerUrl === fileUrl)
                    gridView.activeDrawerUrl = ""
                applyAction: () => root.apply(index)
            }

            StyledRectangularShadow {
                target: wallpaperItem
                enabled: wallpaperItem.isKeyboardSelected
                show: wallpaperItem.isKeyboardSelected
            }
        }

        Keys.onPressed: event => {
            event.accepted = true;
            switch (event.key) {
            case Qt.Key_Slash:
                event.accepted = root.focus;
                if (root.focus)
                    root.searchFocusRequested();
                break;
            case Qt.Key_Up:
                if (currentIndex < root._columns) {
                    currentIndex = -1;
                    root.searchFocusRequested();
                } else {
                    currentIndex -= root._columns;
                }
                break;
            case Qt.Key_Down:
                step(root._columns);
                break;
            case Qt.Key_Left:
                step(-1);
                break;
            case Qt.Key_Right:
                step(1);
                break;
            case Qt.Key_Delete:
                const selected = filteredModel.values[currentIndex];
                if (selected)
                    NoonUtils.trash(selected.fileUrl);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                if (root.apply(currentIndex))
                    NoonUtils.playSound("message");
                break;
            case Qt.Key_Escape:
                root.dismiss();
                break;
            default:
                event.accepted = false;
            }
        }
    }

    PagePlaceholder {
        shown: gridView.count === 0
        title: qsTr("No wallpapers found")
        icon: "image_not_supported"
        anchors.centerIn: parent
    }
}

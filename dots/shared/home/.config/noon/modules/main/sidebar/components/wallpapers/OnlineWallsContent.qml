import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services
import qs.services.wallpapers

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
        const item = gridView._model[index];
        if (!item)
            return;
        gridView.currentIndex = index;
        OnlineWallpaperService.downloadAndApply(item);
    }

    onWidthChanged: layoutDebounce.restart()
    onContentFocusRequested: gridView.forceActiveFocus()

    Binding {
        target: OnlineWallpaperService
        property: "query"
        value: root.debouncedQuery
    }

    Timer {
        id: layoutDebounce
        interval: root.dynamic ? 80 : Animations.durations.normal + 80
        onTriggered: root._layoutWidth = root.width
    }

    ScrollEdgeFade {
        target: gridView
    }

    StyledRectangularShadow {
        target: categoryBar
        transparency: 0.9
        z: 1
    }

    StyledGridView {
        id: gridView
        anchors.fill: parent
        cellWidth: root._cellWidth
        cellHeight: root._cellHeight
        boundsBehavior: Flickable.StopAtBounds
        _model: OnlineWallpaperService?.results.length > 0 ? OnlineWallpaperService?.results : 20

        onContentYChanged: maybeLoadMore()
        onContentHeightChanged: maybeLoadMore()

        function maybeLoadMore() {
            if (contentHeight > 0 && contentY + height >= contentHeight - height * 0.25)
                OnlineWallpaperService.loadMore();
        }

        function step(delta) {
            const next = currentIndex + delta;
            if (next >= 0 && next < count)
                currentIndex = next;
        }

        delegate: Item {
            id: cell
            required property int index
            required property var modelData
            readonly property bool downloading: OnlineWallpaperService.downloadingId === modelData.id

            width: gridView.cellWidth
            height: gridView.cellHeight

            WallpaperItem {
                id: wallpaperItem
                anchors.fill: parent
                anchors.margins: isKeyboardSelected ? 3 * root._spacing : root._spacing
                isKeyboardSelected: gridView.currentIndex === cell.index
                isCurrentWallpaper: WallpaperService.currentWallpaper.toString().includes(cell.modelData.id + ".")
                fileUrl: cell.modelData.thumbUrl
                applyAction: () => root.apply(cell.index)
                enableGestures: false

                StyledRect {
                    z: 999
                    visible: !cell.downloading
                    anchors {
                        bottom: parent.bottom
                        right: parent.right
                        margins: Padding.large
                    }
                    width: resLabel.implicitWidth + Padding.large
                    height: resLabel.implicitHeight + Padding.normal
                    radius: Rounding.normal
                    color: Colors.colPrimary

                    StyledText {
                        id: resLabel
                        anchors.centerIn: parent
                        text: cell.modelData.resolution
                        font.pixelSize: Fonts.sizes.verysmall
                        color: Colors.colOnPrimary
                    }
                }
            }

            StyledRect {
                anchors.fill: parent
                radius: parent.height * 0.05
                color: Colors.colLayer0
                opacity: cell.downloading ? 0.65 : 0
            }

            MaterialLoadingIndicator {
                z: 999
                anchors.centerIn: parent
                loading: cell.downloading
                visible: loading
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
            case Qt.Key_Return:
            case Qt.Key_Enter:
                root.apply(currentIndex);
                break;
            case Qt.Key_Escape:
                root.dismiss();
                break;
            default:
                event.accepted = false;
            }
        }
    }

    StyledRect {
        id: categoryBar
        z: 2
        implicitWidth: 55
        implicitHeight: categoryColumn.implicitHeight + Padding.massive
        color: Colors.colLayer0
        radius: Rounding.full

        anchors {
            right: parent.right
            bottom: parent.bottom
            margins: Padding.huge
        }

        ColumnLayout {
            id: categoryColumn
            anchors.centerIn: parent
            spacing: Padding.small

            Repeater {
                model: OnlineWallpaperService.categories
                delegate: RippleButtonWithIcon {
                    required property int index
                    required property var modelData
                    Layout.alignment: Qt.AlignHCenter
                    toggled: OnlineWallpaperService.selectedCategory === index
                    materialIcon: modelData.icon
                    releaseAction: () => OnlineWallpaperService.selectCategory(index)
                }
            }
        }
    }

    PagePlaceholder {
        shown: !OnlineWallpaperService.isLoading && gridView.count === 0
        title: qsTr("No wallpapers found")
        icon: "image_not_supported"
        anchors.centerIn: parent
    }
}

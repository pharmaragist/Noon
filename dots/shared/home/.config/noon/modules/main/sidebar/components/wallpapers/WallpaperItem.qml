import QtQuick
import qs.common
import qs.common.functions
import qs.common.utils
import qs.common.widgets
import qs.services

SwipeActionCard {
    id: wallpaperItem
    property var fileData
    property string fileUrl: fileData?.fileUrl ?? ""
    property string activeDeleteUrl: ""
    property bool isKeyboardSelected: false
    property bool isCurrentWallpaper: false
    property bool isFavorite: false
    property bool enableDeleteOverlay: true
    property var applyAction: () => WallpaperService.applyWallpaper(fileUrl)
    property var deleteAction: () => NoonUtils.trash(fileUrl)
    property var favoriteAction: () => WallpaperService.toggleFavorite(fileUrl)

    signal requestDeleteOpen
    signal requestDeleteClose

    readonly property bool isVideoFile: NameFilters.matches(fileUrl, NameFilters.Type.Video)

    anchors.fill: parent
    anchors.margins: isKeyboardSelected ? Padding.massive : Padding.large
    itemKey: fileUrl
    activeDrawerKey: activeDeleteUrl
    enableLeftGesture: enableDeleteOverlay
    leftActionFilled: isFavorite
    clickAction: applyAction
    leftAction: favoriteAction
    rightAction: deleteAction

    onRequestDrawerOpen: requestDeleteOpen()
    onRequestDrawerClose: requestDeleteClose()

    Behavior on anchors.margins {
        Anim {}
    }

    contentItem: Item {
        Symbol {
            z: 9999
            icon: "play_arrow"
            iconSize: 20
            visible: wallpaperItem.isVideoFile
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Padding.large
            fill: 1
            color: Colors.colOnSurface
        }

        StyledImage {
            anchors.fill: parent
            source: wallpaperItem.fileData?.thumb ?? wallpaperItem.fileUrl
            sourceSize: Qt.size(wallpaperItem.parent?.implicitWidth ?? 0, wallpaperItem.parent?.implicitHeight ?? 0)
        }

        RoundCorner {
            corner: RoundCorner.BottomRight
            size: 70
            color: Colors.m3.m3primary
            visible: wallpaperItem.isCurrentWallpaper
            z: 99
            anchors.bottom: parent.bottom
            anchors.right: parent.right

            Symbol {
                z: 999
                text: "check"
                fill: 1
                color: Colors.m3.m3onPrimary
                font.pixelSize: 25
                anchors.bottom: parent.bottom
                anchors.right: parent.right
            }
        }
    }
}

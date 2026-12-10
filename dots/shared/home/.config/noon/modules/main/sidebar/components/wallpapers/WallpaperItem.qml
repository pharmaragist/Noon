import QtQuick
import qs.common
import qs.common.functions
import qs.common.utils
import qs.common.widgets
import qs.services

StyledRect {
    id: wallpaperItem
    property var fileData
    property string fileUrl: fileData?.fileUrl ?? ""
    property bool isKeyboardSelected: false
    property bool isCurrentWallpaper: false
    property bool enableDeleteOverlay: true
    property bool resetting: false
    property var applyAction: () => WallpaperService.applyWallpaper(fileUrl)
    property var deleteAction: () => NoonUtils.trash(fileUrl)

    readonly property bool isVideoFile: NameFilters.matches(fileUrl, NameFilters.Type.Video)
    readonly property real revealWidth: 54
    readonly property real revealProgress: Math.min(1, Math.max(0, -contentLayer.x / revealWidth))

    function resetDrawer() {
        resetting = true;
        settleTimer.stop();
        wheelHandler.scrolling = false;
        wheelHandler.virtualX = 0;
        contentLayer.x = 0;
        resetting = false;
    }

    onFileUrlChanged: resetDrawer()
    onEnableDeleteOverlayChanged: if (!enableDeleteOverlay) resetDrawer()

    anchors.fill: parent
    anchors.margins: isKeyboardSelected ? Padding.massive : Padding.large
    radius: Rounding.large
    color: Colors.colLayer2
    clip: true

    Behavior on anchors.margins {
        Anim {}
    }

    StyledRect {
        id: deleteLayer
        visible: wallpaperItem.enableDeleteOverlay && contentLayer.x < -0.5
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
        width: Math.min(parent.width, Math.max(0, -contentLayer.x + wallpaperItem.radius))
        radius: wallpaperItem.radius
        color: Colors.colError
        enableAnimations: false

        MouseArea {
            width: 40
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                rightMargin: 7
            }
            cursorShape: Qt.PointingHandCursor
            enabled: wallpaperItem.enableDeleteOverlay && wallpaperItem.revealProgress > 0.6
            onClicked: {
                wallpaperItem.resetDrawer();
                wallpaperItem.deleteAction();
            }

            Symbol {
                anchors.centerIn: parent
                text: "delete"
                font.pixelSize: 24
                fill: 1
                color: Colors.colOnError
                opacity: 0.35 + 0.65 * wallpaperItem.revealProgress
                scale: 0.72 + 0.28 * wallpaperItem.revealProgress
            }
        }
    }

    StyledRectangularShadow {
        target: contentLayer
        visible: wallpaperItem.enableDeleteOverlay && contentLayer.x < -0.5
        z: 2
    }

    StyledRect {
        id: contentLayer
        z: 3
        width: parent.width
        height: parent.height
        radius: wallpaperItem.radius
        color: Colors.colLayer2
        clip: true
        enableAnimations: false

        Behavior on x {
            enabled: !wheelHandler.scrolling && !wallpaperItem.resetting
            SAnim {}
        }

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
            source: fileData?.thumb ?? fileUrl
            sourceSize: Qt.size(wallpaperItem.parent.implicitWidth, wallpaperItem.parent.implicitHeight)
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: contentLayer.x < -1 ? wheelHandler.snap(0) : applyAction()
        }

        RoundCorner {
            corner: RoundCorner.BottomRight
            size: 70
            color: Colors.m3.m3primary
            visible: isCurrentWallpaper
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

    Timer {
        id: settleTimer
        interval: 110
        onTriggered: wheelHandler.snap(contentLayer.x <= -wallpaperItem.revealWidth * 0.45 ? -wallpaperItem.revealWidth : 0)
    }

    WheelHandler {
        id: wheelHandler
        enabled: wallpaperItem.enableDeleteOverlay
        orientation: Qt.Horizontal
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property bool scrolling: false
        property real virtualX: 0

        function snap(target) {
            scrolling = false;
            contentLayer.x = virtualX = target;
        }

        onWheel: event => {
            if (!scrolling) {
                scrolling = true;
                virtualX = contentLayer.x;
            }

            const dx = event.pixelDelta.x || event.angleDelta.x * 0.35;
            const gain = dx < 0 ? (virtualX < -wallpaperItem.revealWidth ? 0.22 : 0.65) : 0.85;
            virtualX = Math.max(-wallpaperItem.revealWidth - 80, Math.min(0, virtualX + dx * gain));

            if (virtualX >= -wallpaperItem.revealWidth) {
                contentLayer.x = -Math.pow(-virtualX / wallpaperItem.revealWidth, 1.35) * wallpaperItem.revealWidth;
            } else {
                const over = -wallpaperItem.revealWidth - virtualX;
                contentLayer.x = -wallpaperItem.revealWidth - (over * 22) / (over + 22);
            }

            settleTimer.restart();
            event.accepted = true;
        }
    }
}

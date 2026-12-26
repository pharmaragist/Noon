import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

ListView {
    id: root

    property var colors: MediaPlayerService?.colors
    readonly property string libPath: (Mem.options.beats?.directory ?? "") + "/"
    readonly property string currentFile: BeatsService.currentTrackIndexedInfo?.file ?? ""

    clip: true
    spacing: 4
    cacheBuffer: 120
    topMargin: Padding.large
    bottomMargin: Padding.large
    leftMargin: Padding.large
    rightMargin: Padding.large

    model: (BeatsService.library || []).filter(t => t && (t.title || t.file))

    function playFrom(track) {
        const files = (model || []).map(t => t.file).filter(Boolean);
        if (files.length === 0)
            return;
        const at = Math.max(0, files.indexOf(track?.file));
        BeatsService.playFiles(files.slice(at).concat(files.slice(0, at)));
    }

    function scrollToCurrent() {
        const idx = (model || []).findIndex(t => t?.file === currentFile);
        if (idx >= 0)
            positionViewAtIndex(idx, ListView.Center);
    }

    Component.onCompleted: Qt.callLater(scrollToCurrent)
    onCurrentFileChanged: Qt.callLater(scrollToCurrent)

    delegate: Item {
        id: row
        required property var modelData
        readonly property bool isCurrent: !!modelData?.file && modelData.file === root.currentFile

        width: root.width - root.leftMargin - root.rightMargin
        height: 68

        StyledRect {
            anchors.fill: parent
            radius: Rounding.large
            color: row.isCurrent ? (root.colors?.colPrimaryContainer ?? root.colors?.colPrimary) : (root.colors?.colLayer2Hover ?? root.colors?.colLayer2)
            opacity: row.isCurrent ? 0.55 : (mouse.containsMouse ? 0.45 : 0)

            Behavior on opacity {
                Anim {}
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Padding.small
            anchors.rightMargin: Padding.normal
            spacing: Padding.normal

            CroppedImage {
                visible: !!row.modelData?.cover
                implicitSize: 50
                radius: Rounding.normal
                source: row.modelData?.cover ? (root.libPath + row.modelData.cover) : ""
                Layout.preferredWidth: 50
                Layout.preferredHeight: 50
                Layout.minimumWidth: 50
                Layout.maximumWidth: 50
                Layout.minimumHeight: 50
                Layout.maximumHeight: 50
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: row.modelData?.title || row.modelData?.file || "Unknown"
                    font: Fonts.request("title", 17, {
                        weight: row.isCurrent ? Font.Bold : Font.Medium
                    })
                    color: row.isCurrent ? root.colors?.colPrimary : root.colors?.colOnLayer2
                    elide: Text.ElideRight
                    truncate: true
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: row.modelData?.artist || ""
                    font: Fonts.request("main", 13)
                    color: root.colors?.colSubtext
                    elide: Text.ElideRight
                    truncate: true
                }
            }

            Symbol {
                visible: row.isCurrent
                fill: 1
                font.pixelSize: 20
                text: "graphic_eq"
                color: root.colors?.colPrimary
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.playFrom(row.modelData)
        }
    }
}

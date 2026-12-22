import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import "moods.js" as Moods

BlobPanel {
    id: root

    property bool requested: false
    property var anchorBlob: null
    property bool suppressed: false
    readonly property string current: Mem.buddy.options.style ?? "capsule"
    readonly property real pickerWidth: contentWrap.implicitWidth + Padding.massive * 2
    readonly property real pickerHeight: contentWrap.implicitHeight + Padding.massive * 2

    signal picked(string style)

    active: root.requested && !root.suppressed
    length: root.horiz ? pickerWidth : pickerHeight
    depth: root.horiz ? pickerHeight : pickerWidth
    pos: {
        const b = root.anchorBlob, span = root.horiz ? (root.panel?.width ?? 0) : (root.panel?.height ?? 0);
        if (!b || span <= 0 || isNaN(b.pos))
            return NaN;
        let start = b.pos + b.length + 75;
        if (start + root.length > span)
            start = b.pos - root.length - 75;
        return Math.max(0, Math.min(span - root.length, start));
    }
    dismissOnOutside: true
    lazy: true

    onDismissed: root.requested = false
    onSuppressedChanged: if (suppressed)
        root.requested = false
    onOpened: contentWrap.forceActiveFocus()

    FocusScope {
        id: contentWrap
        implicitWidth: layout.implicitWidth
        implicitHeight: layout.implicitHeight

        Keys.onEscapePressed: root.requested = false

        ColumnLayout {
            id: layout
            anchors.centerIn: parent
            spacing: Padding.huge

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: "Buddy style"
                color: Colors.colOnLayer0
                font: Fonts.request("banner", "huge")
            }
            Spacer {}
            GridLayout {
                columns: 5
                columnSpacing: Padding.normal
                rowSpacing: Padding.normal

                Repeater {
                    model: Moods.STYLES
                    delegate: StyleTile {
                        required property string modelData
                        style: modelData
                    }
                }
            }
        }
    }

    component StyleTile: StyledRect {
        id: tile
        property string style: ""
        readonly property bool selected: root.current === style
        implicitWidth: 62
        implicitHeight: 60
        radius: Rounding.large
        color: selected ? Colors.colPrimaryContainer
            : tileArea.containsMouse ? Colors.colLayer2Hover
            : Colors.colLayer2
        scale: tileArea.pressed ? 0.95 : 1

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Padding.tiny

            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 2

                Repeater {
                    model: [-1, 1]

                    Eye {
                        required property int modelData
                        side: modelData
                        eyeSize: 16
                        style: tile.style
                        mood: "neutral"
                        eyeColor: tile.selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                    }
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.style.charAt(0).toUpperCase() + tile.style.slice(1)
                color: tile.selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2
                font: Fonts.request("main", "verysmall")
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.picked(tile.style);
                root.requested = false;
            }
        }
    }
}

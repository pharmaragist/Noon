import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.data
import qs.services

BlobPanel {
    id: root

    property bool requested: false
    property bool suppressed: false
    property bool editMode: false
    readonly property var clock: Mem.states.desktop.clock
    readonly property string fontFamily: Mem.options.desktop.clock.font
    readonly property bool horizontal: clock.horizontal ?? false
    readonly property bool docked: clock.docked ?? true
    readonly property real outerPad: Padding.massive
    readonly property real panelWidth: 620
    readonly property real panelHeight: contentWrap.implicitHeight + outerPad * 2

    signal dockToggled(bool docked)
    signal editModeToggled(bool enabled)
    signal resetRequested

    side: BarData.position === "bottom" ? "top" : "bottom"
    active: root.requested && !root.suppressed
    length: root.horiz ? panelWidth : panelHeight
    depth: root.horiz ? panelHeight : panelWidth
    dismissOnOutside: true
    focusable: true
    focusItem: contentWrap
    lazy: true

    onDismissed: root.requested = false
    onSuppressedChanged: if (suppressed)
        root.requested = false
    onOpened: {
        const list = Fonts.candidates.display ?? [];
        const idx = list.indexOf(root.fontFamily);
        if (idx >= 0)
            fontList.positionViewAtIndex(idx, ListView.Center);
    }

    FocusScope {
        id: contentWrap
        anchors.margins: root.outerPad
        implicitWidth: root.panelWidth - root.outerPad * 2
        implicitHeight: layout.implicitHeight

        Keys.onEscapePressed: root.requested = false

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: Padding.veryhuge

            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.large

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Padding.verysmall

                    StyledText {
                        Layout.fillWidth: true
                        text: "Clock"
                        color: Colors.colOnLayer0
                        font: Fonts.request("banner", "huge")
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: "Double-click clock to move or resize"
                        color: Colors.colSubtext
                        font.pixelSize: Fonts.sizes.small
                    }
                }

                RowLayout {
                    spacing: Padding.normal

                    ActionPill {
                        icon: "restart_alt"
                        text: "Reset"
                        onClicked: root.resetRequested()
                    }

                    ActionPill {
                        icon: root.editMode ? "check" : "open_with"
                        text: root.editMode ? "Done" : "Edit"
                        filled: root.editMode
                        onClicked: root.editModeToggled(!root.editMode)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.veryhuge

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 3
                    spacing: Padding.large

                    LabelRow {
                        icon: "dashboard"
                        text: "Layout"
                        meta: root.horizontal ? "Horizontal" : "Vertical"
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Padding.normal

                        LayoutTile {
                            label: "Vertical"
                            selected: !root.horizontal
                            horizontalGlyph: false
                            onClicked: root.clock.horizontal = false
                        }

                        LayoutTile {
                            label: "Horizontal"
                            selected: root.horizontal
                            horizontalGlyph: true
                            onClicked: root.clock.horizontal = true
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 2
                    spacing: Padding.large

                    LabelRow {
                        icon: "push_pin"
                        text: "Position"
                        meta: root.docked ? "Docked" : "Free"
                    }

                    StyledRect {
                        id: dockTile
                        Layout.fillWidth: true
                        implicitHeight: 74
                        radius: Rounding.large
                        color: dockArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer2

                        Behavior on color {
                            CAnim {}
                        }

                        MouseArea {
                            id: dockArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.dockToggled(!root.docked)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Padding.veryhuge
                            anchors.rightMargin: Padding.verylarge
                            spacing: Padding.normal

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Padding.verysmall

                                StyledText {
                                    text: "Docked"
                                    color: Colors.colOnLayer2
                                    font.pixelSize: Fonts.sizes.small
                                }

                                StyledText {
                                    text: "Bottom-left pin"
                                    color: Colors.colSubtext
                                    font.pixelSize: Fonts.sizes.verysmall
                                }
                            }

                            StyledSwitch {
                                checked: root.docked
                                onClicked: root.dockToggled(checked)
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Padding.large

                LabelRow {
                    icon: "title"
                    text: "Font"
                    meta: root.fontFamily
                }

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 88

                    ListView {
                        id: fontList
                        anchors.fill: parent
                        orientation: ListView.Horizontal
                        spacing: Padding.normal
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: Fonts.candidates.display

                        delegate: FontTile {
                            required property string modelData
                            family: modelData
                        }
                    }

                    ScrollEdgeFade {
                        anchors.fill: parent
                        target: fontList
                        vertical: false
                        z: 1
                    }

                    WheelHandler {
                        target: null
                        onWheel: event => {
                            const delta = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y;
                            const maxX = Math.max(0, fontList.contentWidth - fontList.width);
                            fontList.contentX = Math.max(0, Math.min(maxX, fontList.contentX - delta * 0.8));
                            event.accepted = true;
                        }
                    }
                }
            }
        }
    }

    component LabelRow: RowLayout {
        id: labelRow
        property string icon: ""
        property string text: ""
        property string meta: ""

        Layout.fillWidth: true
        spacing: Padding.normal

        Symbol {
            text: labelRow.icon
            font.pixelSize: 16
            color: Colors.colSubtext
        }

        StyledText {
            Layout.fillWidth: true
            text: labelRow.text
            color: Colors.colOnLayer2
            font.pixelSize: Fonts.sizes.small
        }

        StyledText {
            visible: !!labelRow.meta
            text: labelRow.meta
            color: Colors.colOnLayer0
            font.pixelSize: Fonts.sizes.small
            elide: Text.ElideRight
            Layout.maximumWidth: 240
            font.features: ({
                    tnum: 1
                })
        }
    }

    component ActionPill: StyledRect {
        id: pill
        property string icon: ""
        property string text: ""
        property bool filled: false

        signal clicked

        implicitWidth: pillRow.implicitWidth + Padding.massive + Padding.normal
        implicitHeight: 40
        radius: Rounding.full
        color: filled
            ? (pillArea.containsMouse ? Colors.colPrimaryHover : Colors.colPrimary)
            : (pillArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer2)
        scale: pillArea.pressed ? 0.96 : 1

        Behavior on color {
            CAnim {}
        }

        Behavior on scale {
            SAnim {}
        }

        RowLayout {
            id: pillRow
            anchors.centerIn: parent
            spacing: Padding.normal

            Symbol {
                visible: !!pill.icon
                text: pill.icon
                font.pixelSize: 16
                color: pill.filled ? Colors.colOnPrimary : Colors.colOnLayer2
            }

            StyledText {
                text: pill.text
                color: pill.filled ? Colors.colOnPrimary : Colors.colOnLayer2
                font.pixelSize: Fonts.sizes.small
            }
        }

        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }

    component LayoutTile: StyledRect {
        id: tile
        property string label: ""
        property bool selected: false
        property bool horizontalGlyph: false
        readonly property color ink: selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2

        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 74
        radius: selected ? Rounding.verylarge : Rounding.large
        color: selected ? Colors.colPrimaryContainer : tileArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer2
        scale: tileArea.pressed ? 0.96 : 1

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
            anchors.centerIn: parent
            spacing: Padding.large

            Item {
                implicitWidth: 34
                implicitHeight: 28

                Grid {
                    anchors.centerIn: parent
                    visible: !tile.horizontalGlyph
                    columns: 2
                    spacing: 3

                    Repeater {
                        model: 4

                        Rectangle {
                            width: 11
                            height: 11
                            radius: 3
                            color: tile.ink
                        }
                    }
                }

                Row {
                    anchors.centerIn: parent
                    visible: tile.horizontalGlyph
                    spacing: 2

                    Repeater {
                        model: 5

                        Rectangle {
                            required property int index

                            width: index === 2 ? 3 : 6
                            height: 14
                            radius: 2
                            opacity: index === 2 ? 0.5 : 1
                            color: tile.ink
                        }
                    }
                }
            }

            StyledText {
                text: tile.label
                color: tile.ink
                font.pixelSize: Fonts.sizes.small
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.clicked()
        }
    }

    component FontTile: StyledRect {
        id: tile
        property string family: ""
        readonly property bool selected: root.fontFamily === family
        readonly property color ink: selected ? Colors.colOnPrimaryContainer : Colors.colOnLayer2

        implicitWidth: 92
        implicitHeight: 88
        radius: selected ? Rounding.full : Rounding.large
        color: selected ? Colors.colPrimaryContainer : tileArea.containsMouse ? Colors.colLayer2Hover : Colors.colLayer2
        scale: tileArea.pressed ? 0.94 : 1

        Behavior on radius {
            SAnim {}
        }

        Behavior on color {
            CAnim {}
        }

        Behavior on scale {
            SAnim {}
        }

        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - Padding.veryhuge
            spacing: Padding.verysmall

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: "12"
                font.family: tile.family
                font.pixelSize: 28
                color: tile.ink
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: tile.family
                color: tile.ink
                font: Fonts.request("main", "verysmall")
            }
        }

        MouseArea {
            id: tileArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Mem.options.desktop.clock.font = tile.family
        }
    }
}

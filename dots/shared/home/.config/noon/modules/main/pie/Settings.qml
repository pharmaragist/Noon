import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common
import qs.common.widgets

BlobPanel {
    id: root

    property bool requested: false
    readonly property var app: Mem.options.pie.appearance
    readonly property var beh: Mem.options.pie.behavior
    readonly property var posModes: ["cursor", "center", "fixed"]
    readonly property real panelWidth: 480
    readonly property real panelHeight: contentWrap.implicitHeight + Padding.veryhuge * 2

    name: "pie-settings"
    side: "bottom"
    active: root.requested
    length: root.horiz ? panelWidth : panelHeight
    depth: root.horiz ? panelHeight : panelWidth
    dismissOnOutside: true
    focusable: true
    focusItem: contentWrap
    lazy: true

    onDismissed: Globals.main.pie.showSettings = false

    FocusScope {
        id: contentWrap
        anchors.margins: Padding.veryhuge
        implicitWidth: root.panelWidth - Padding.veryhuge * 2
        implicitHeight: layout.implicitHeight

        Keys.onEscapePressed: Globals.main.pie.showSettings = false

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: Padding.veryhuge

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.normal

                StyledText {
                    Layout.fillWidth: true
                    text: "Pie Menu"
                    color: Colors.colOnLayer0
                    font: Fonts.request("banner", "huge")
                }

                RippleButton {
                    implicitHeight: 34
                    implicitWidth: editRow.implicitWidth + Padding.huge * 2
                    buttonRadius: Rounding.full
                    colBackground: Colors.colSecondaryContainer
                    onClicked: {
                        Globals.main.pie.showSettings = false;
                        Quickshell.execDetached(["bash", "-c", "${EDITOR:-xdg-open} ~/.noon/user/options.json"]);
                    }
                    contentItem: RowLayout {
                        id: editRow
                        anchors.centerIn: parent
                        spacing: Padding.verysmall
                        Symbol {
                            text: "edit"
                            iconSize: 16
                            color: Colors.colOnSecondaryContainer
                        }
                        StyledText {
                            text: "options.json"
                            font.pixelSize: Fonts.sizes.small
                            color: Colors.colOnSecondaryContainer
                        }
                    }
                }

                StyledSwitch {
                    checked: Mem.options.pie.enabled ?? true
                    onClicked: Mem.options.pie.enabled = checked
                }
            }

            // Behavior row
            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.huge

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignBottom
                    spacing: Padding.small

                    LabelRow {
                        icon: "my_location"
                        text: "Position"
                    }

                    StyledComboBox {
                        Layout.fillWidth: true
                        _model: root.posModes
                        currentIndex: Math.max(0, root.posModes.indexOf(root.beh.positionMode ?? "cursor"))
                        onCurrentIndexChanged: {
                            const v = root.posModes[currentIndex];
                            if (v && root.beh.positionMode !== v)
                                root.beh.positionMode = v;
                        }
                    }
                }

                ColumnLayout {
                    Layout.preferredWidth: 118
                    Layout.alignment: Qt.AlignBottom
                    spacing: Padding.small

                    LabelRow {
                        icon: "timer"
                        text: "Close (ms)"
                    }

                    StyledSpinBox {
                        Layout.fillWidth: true
                        from: 0
                        to: 250
                        value: root.beh.postCloseDelayMs ?? 55
                        onValueChanged: {
                            if (root.beh.postCloseDelayMs !== value)
                                root.beh.postCloseDelayMs = value;
                        }
                    }
                }
            }

            // Geometry sliders
            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.veryhuge

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Padding.verysmall

                    LabelRow {
                        icon: "radio_button_unchecked"
                        text: "Inner Radius"
                        meta: `${root.app.innerRadius ?? 54}px`
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        from: 32
                        to: 90
                        value: root.app.innerRadius ?? 54
                        onMoved: root.app.innerRadius = Math.round(value)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Padding.verysmall

                    LabelRow {
                        icon: "adjust"
                        text: "Outer Radius"
                        meta: `${root.app.radius ?? 108}px`
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        from: 80
                        to: 160
                        value: root.app.radius ?? 108
                        onMoved: {
                            const r = Math.round(value);
                            root.app.radius = r;
                            root.app.childInnerRadius = r + 8;
                            root.app.childOuterRadius = r + 60;
                        }
                    }
                }
            }

            // Flare & Toggles
            RowLayout {
                Layout.fillWidth: true
                spacing: Padding.veryhuge

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Padding.verysmall

                    LabelRow {
                        icon: "open_in_full"
                        text: "Hover Flare"
                        meta: `${root.app.flarePx ?? 7}px`
                    }

                    StyledSlider {
                        Layout.fillWidth: true
                        from: 0
                        to: 18
                        value: root.app.flarePx ?? 7
                        onMoved: root.app.flarePx = Math.round(value)
                    }
                }

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Padding.small

                    RowLayout {
                        spacing: Padding.normal
                        StyledText {
                            text: "Animations"
                            color: Colors.colOnLayer2
                            font.pixelSize: Fonts.sizes.small
                        }
                        StyledSwitch {
                            checked: root.app.animationsEnabled ?? true
                            onClicked: root.app.animationsEnabled = checked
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
        spacing: Padding.small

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
            font.features: ({
                    tnum: 1
                })
        }
    }
}

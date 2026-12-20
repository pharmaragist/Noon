import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

BlobPanel {
    id: root

    property real value: 0
    property string icon: ""
    property bool volumeMode: false
    readonly property string theme: Mem.options.osd.style ?? "Simple"
    readonly property var specs: ({
            Simple: {
                side: volumeMode ? "right" : "left",
                length: 208,
                depth: 34,
                comp: slimComp
            },
            Pixel: {
                side: volumeMode ? "right" : "left",
                length: 280,
                depth: 55,
                comp: pillComp
            },
            BottomPill: {
                side: "bottom",
                length: Sizes.osd.bottomPill.width,
                depth: Sizes.osd.bottomPill.height,
                comp: bottomPillComp
            }
        })
    readonly property var spec: specs[theme] ?? specs.Simple

    signal valueModified(real newValue)
    signal interactionStarted
    signal interactionEnded

    side: spec.side
    length: spec.length
    depth: spec.depth
    dismissOnOutside: false
    onHoveredChanged: hovered ? interactionStarted() : interactionEnded()
    lazy: true

    Loader {
        sourceComponent: root.spec.comp
    }

    readonly property Component slimComp: Item {
        anchors.fill: parent

        StyledRect {
            anchors.centerIn: parent
            width: 14
            height: 180
            radius: Rounding.tiny
            clip: true
            color: Colors.colBackground

            StyledRect {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                bouncy: true
                height: Math.max(0, Math.min(1, root.value) * parent.height - 1)
                color: Colors.colOnLayer0
                radius: Rounding.tiny
            }
        }
    }

    readonly property Component pillComp: ColumnLayout {
        anchors.fill: parent
        spacing: 4

        Item {
            id: symbol

            Layout.fillWidth: true
            implicitHeight: width

            MaterialShape {
                anchors.centerIn: parent
                implicitSize: 35
                rotation: 360 * root.value
                color: root.value > 0 ? Colors.colPrimary : Colors.colLayer2
                shape: MaterialShape.Shape.Cookie9Sided

                Behavior on rotation {
                    Anim {}
                }
            }

            Symbol {
                anchors.centerIn: symbol
                fill: 1
                text: root.icon
                font.pixelSize: 16
                color: root.value > 0 ? Colors.colOnPrimary : Colors.colOnLayer2
            }
        }

        VStyledSlider {
            Layout.bottomMargin: Padding.massive
            Layout.alignment: Qt.AlignHCenter
            icon: "music_note"
            value: 1 - root.value
        }
    }

    readonly property Component bottomPillComp: RowLayout {
        anchors.fill: parent
        anchors.margins: Padding.verylarge
        anchors.rightMargin: Padding.massive
        spacing: Padding.veryhuge

        StyledRect {
            Layout.fillHeight: true
            implicitSize: height
            color: root.value > 0 ? Colors.colPrimary : Colors.colLayer2
            radius: Rounding.full

            Symbol {
                anchors.centerIn: parent
                fill: 1
                color: root.value === 0 ? Colors.colOnSurface : Colors.colOnPrimary
                icon: root.icon
                iconSize: 24
            }
        }

        StyledProgressBar {
            Layout.alignment: Qt.AlignCenter
            Layout.fillWidth: true
            valueBarHeight: 5
            highlightHeight: 25
            showProgressIndicator: false
            valueBarGap: 4
            value: root.value
            animateOnStart: false
        }
    }
}

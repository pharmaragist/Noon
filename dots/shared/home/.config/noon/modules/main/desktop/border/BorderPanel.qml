import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.data
import qs.common
import qs.common.utils
import qs.common.widgets

StyledPanel {
    id: root

    default property alias blobItems: layer.data

    function addBlob(props) {
        return blobComponent.createObject(layer, props);
    }

    name: "border"
    layerName: "noanim_blurred_layer"
    color: "transparent"
    visible: true
    _layer: "Top"
    fill: true
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: false
    WlrLayershell.keyboardFocus: layer.hasFocusable ? WlrKeyboardFocus.Exclusive : (layer.hasOpenBlob ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None)

    mask: Region {
        Region {
            item: container
            Region {
                item: cutout
                intersection: Intersection.Subtract
            }
        }
        Region {
            regions: masks.instances
        }
        Region {
            width: dismissArea.visible ? root.width : 0
            height: dismissArea.visible ? root.height : 0
        }
    }

    Component {
        id: blobComponent
        Blob {}
    }

    Variants {
        id: masks
        model: layer.blobs

        Region {
            required property var modelData
            item: modelData.hit
        }
    }

    Item {
        id: container

        readonly property var margins: {
            const base = Sizes.frameThickness;
            const m = {
                left: base,
                right: base,
                top: base,
                bottom: base
            };
            m[BarData.position] = (BarData.currentInfo?.appearance?.size ?? 0) + base / 2;
            return m;
        }

        anchors.fill: parent

        Item {
            id: cutout
            anchors {
                fill: parent
                leftMargin: container.margins.left
                rightMargin: container.margins.right
                topMargin: container.margins.top
                bottomMargin: container.margins.bottom
            }
        }

        FrameShape {
            hole: cutout
        }

        Rectangle {
            z: -1
            anchors.fill: parent
            color: Colors.colScrim
            opacity: Globals.main.editMode ? 0.6 : layer.dimLevel
            visible: opacity > 0
        }

        MouseArea {
            id: dismissArea

            visible: layer.blobs.some(b => b.open && b.dismissOnOutside)
            anchors.fill: parent
            onClicked: layer.blobs.forEach(b => {
                if (b.dismissOnOutside)
                    b.open = false;
            })
        }

        Item {
            id: layer

            property var blobs: []
            readonly property bool hasFocusable: blobs.some(b => b.open && b.focusable)
            readonly property bool hasOpenBlob: blobs.some(b => b.open)
            readonly property real dimLevel: blobs.reduce((a, b) => Math.max(a, b.dimAround * b.pt), 0)
            readonly property var margins: container.margins

            function register(b) {
                blobs = [...blobs, b];
            }
            function unregister(b) {
                blobs = blobs.filter(x => x !== b);
            }

            Connections {
                target: BarData
                function onPositionChanged() {
                    Exclusions._sharedBlobs = {};
                    for (const b of [...layer.blobs])
                        b.destroy();
                }
            }

            anchors.fill: parent
        }
    }
}

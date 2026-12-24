import QtQuick
import qs.data
import qs.common
import qs.common.widgets
import qs.common.utils

import "layouts"
import "components"

Variants {
    model: Mem.options.bar.behavior.showOnAll ? MonitorsInfo.all : MonitorsInfo.main

    StyledLoader {
        id: panelLoader

        required property var modelData
        sourceComponent: barPanel

        Connections {
            target: BarData
            function onPositionChanged() {
                panelLoader.reload();
            }
        }

        Component {
            id: barPanel

            StyledPanel {
                id: bar

                readonly property string pos: BarData.position
                readonly property bool vertical: pos === "left" || pos === "right"
                readonly property bool isSleek: BarData.currentState.layout.includes("Sleek")
                readonly property int barSize: isSleek ? 25 : (BarData.currentInfo?.appearance?.size ?? 40)

                screen: panelLoader.modelData
                layerName: "blurred_layer"
                _layer: "Top"
                fill: false
                implicitWidth: vertical ? barSize : (screen?.width ?? 0)
                implicitHeight: vertical ? (screen?.height ?? 0) : barSize
                exclusiveZone: barSize

                anchors {
                    left: pos !== "right"
                    right: pos !== "left"
                    top: pos !== "bottom"
                    bottom: pos !== "top"
                }

                mask: Region {
                    item: contentLoader
                }

                blur: BlurRegion {
                    item: contentLoader
                }

                StyledLoader {
                    id: contentLoader
                    anchors.fill: parent
                    source: Qt.resolvedUrl(`layouts/${BarData.currentState.layout}.qml`)
                    binds: {
                        "barRoot": () => bar
                    }
                }
            }
        }
    }
}

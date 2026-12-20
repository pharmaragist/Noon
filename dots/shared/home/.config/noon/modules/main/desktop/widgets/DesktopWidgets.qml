import QtQuick
import Quickshell
import qs.common
import qs.common.widgets
import qs.services
import qs.data
import "../widgets"

Item {
    id: root

    readonly property string widgetsPath: "../widgets/"
    readonly property bool rightMode: BarData.position === "left" || BarData.position === "top"

    implicitWidth: 400
    anchors.top: parent.top
    anchors.left: !rightMode ? parent.left : undefined
    anchors.right: rightMode ? parent.right : undefined
    anchors.leftMargin: marginFor("left")
    anchors.topMargin: marginFor("top")
    anchors.rightMargin: marginFor("right")

    onRightModeChanged: {
        ldr.sourceComponent = null;
        ldr.sourceComponent = flowComponent;
    }

    function marginFor(side) {
        const base = Mem.wm.gaps_out + Sizes.elevationMargin + Padding.large;
        return BarData.position === side ? BarData.currentBarExclusiveSize + base : base;
    }

    WidgetsData {
        id: wData
    }

    StyledLoader {
        id: ldr
        anchors.fill: parent
        active: Mem.options.desktop.widgets.enabled
        sourceComponent: flowComponent
    }

    Component {
        id: flowComponent

        StyledFlow {
            id: flow
            anchors.fill: parent
            anchors.margins: Padding.large
            spacing: Padding.huge
            layoutDirection: root.rightMode ? Qt.RightToLeft : Qt.LeftToRight

            Repeater {
                model: ScriptModel {
                    values: wData.desktopWidgets
                }

                delegate: Item {
                    id: delegated
                    required property var modelData

                    readonly property string widgetSize: modelData?.size ?? "normal"
                    readonly property int cols: ({
                            small: 4,
                            large: 1,
                            xlarge: 1
                        })[widgetSize] ?? 2

                    width: Math.max(0, (flow.width - flow.spacing * (cols - 1)) / cols)
                    height: widgetSize === "small" ? 100 : (widgetSize === "xlarge" ? 400 + flow.spacing : 200)

                    StyledLoader {
                        id: loader
                        anchors.fill: parent
                        source: modelData?.isPlugin ? (modelData.entry ?? "") : (modelData?.component ? root.widgetsPath + modelData.component + ".qml" : "")
                        onLoaded: {
                            _item.widgetData = Qt.binding(() => delegated.modelData);
                            if ("window" in _item)
                                _item.window = Qt.binding(() => root);
                        }
                    }

                    SizeOverlay {
                        id: sizeOvl
                        z: 10
                        widgetData: delegated.modelData
                        radius: loader._item?.radius ?? Rounding.large
                        colors: loader._item?.colors ?? Colors
                    }

                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: sizeOvl.show = !sizeOvl.show
                    }
                }
            }
        }
    }
}

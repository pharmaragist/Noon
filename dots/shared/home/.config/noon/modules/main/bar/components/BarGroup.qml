import QtQuick
import QtQuick.Layouts
import qs.data
import qs.common
import qs.common.widgets

StyledRect {
    id: root
    property var barRoot
    property int barSize: -1
    property bool vertical: false
    property bool verticalMode: false
    property bool active: BarData.currentInfo.appearance.barGroup
    property color colBackground: Colors.colSurfaceContainer
    property string side: "left"
    property string position: "top"
    readonly property int defaultVerbositySize: _sizes[BarData.currentInfo.appearance.maxModuleSize]
    readonly property real padding: Padding.small
    readonly property var _sizes: ({
            "small": 100,
            "normal": 150,
            "large": 200,
            "verylarge": 250,
            "huge": 300
        })
    color: active ? colBackground : "transparent"
    radius: Rounding.large
    clip: true
    // bouncy: false
    Layout.fillHeight: !vertical
    Layout.fillWidth: vertical
    Layout.topMargin: if (!vertical)
        padding
    Layout.bottomMargin: if (!vertical)
        padding
    Layout.rightMargin: if (vertical)
        padding
    Layout.leftMargin: if (vertical)
        padding

    function cap(size, max = this.defaultVerbositySize) {
        return Math.min(size, max);
    }
}

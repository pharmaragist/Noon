import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.data
import "../sliders"

LayerRect {
    Layout.fillWidth: true
    radius: Rounding.verylarge
    visible: Mem.options.sidebar.appearance.showSliders ?? false
    implicitHeight: sliders.implicitHeight + Padding.massive

    ColumnLayout {
        id: sliders

        spacing: Padding.verysmall

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Padding.huge
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Padding.verysmall

        BrightnessSlider {}
        VolumeOutputSlider {}
        VolumeInputSlider {}
    }
}

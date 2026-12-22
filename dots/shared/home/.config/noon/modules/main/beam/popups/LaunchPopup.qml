import QtQuick
import QtQuick.Layouts
import qs.data
import qs.common
import qs.common.widgets

BeamPopupItem {
    id: root
    readonly property var appEntry: BeamData?.suggestedApp
    implicitHeight: 80

    RowLayout {
        anchors.fill: parent
        anchors.margins: Padding.normal
        anchors.rightMargin: Padding.huge
        anchors.leftMargin: Padding.huge
        spacing: Padding.huge

        StyledIconImage {
            _source: root.appEntry?.icon ?? ""
            visible: BeamData.activeState === "launch"
            implicitSize: 48
        }

        StyledText {
            Layout.fillWidth: true
            truncate: true
            text: appEntry?.title ?? ""
            color:Colors.colOnSurface
            font: Fonts.request("title", 20, {
                weight: 600
            })
        }
    }
}

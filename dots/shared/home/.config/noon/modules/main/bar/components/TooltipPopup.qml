import QtQuick
import QtQuick.Layouts
import qs.common
import qs.common.widgets
import qs.services

StyledPopup {
    id: root
    contentMargins: 20
    property alias text: txt.text

    Item {
        anchors.centerIn: parent
        implicitWidth: txt.contentWidth + Padding.normal
        implicitHeight: txt.contentHeight + Padding.normal

        StyledText {
            id: txt
            anchors.centerIn: parent
            font: Fonts.request("main", "normal")
            color: Colors.colOnLayer0
        }
    }
}

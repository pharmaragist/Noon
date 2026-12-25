import QtQuick
import qs.common
import qs.common.widgets
import qs.services

BarGroup {
    id: root
    implicitHeight: clock.implicitHeight + (active ? Padding.massive : Padding.small)

    MouseArea {
        id: eventArea
        hoverEnabled: true
        anchors.fill: parent
    }

    Text {
        id: clock
        anchors.centerIn: parent
        horizontalAlignment: Text.AlignHCenter
        text: DateTimeService.hour + "\n" + DateTimeService.minute
        font.family: Fonts.family.main
        font.pixelSize: 18
        color: Colors.colOnSurfaceVariant
    }

    ClockPopup {
        hoverTarget: eventArea
    }
}

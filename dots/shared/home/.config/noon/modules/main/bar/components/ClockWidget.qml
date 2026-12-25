import QtQuick
import qs.common
import qs.common.widgets
import qs.services
import qs.data

BarGroup {
    id: root
    vertical: false
    implicitWidth: clock.implicitWidth + (active ? Padding.massive : Padding.small)

    MouseArea {
        id: eventArea
        hoverEnabled: true
        anchors.fill: parent
    }

    Text {
        id: clock
        anchors.centerIn: parent
        text: DateTimeService.hour + ":" + DateTimeService.minute
        font.family: Fonts.family.main
        font.pixelSize: 18
        color: Colors.colOnSurfaceVariant
    }

    ClockPopup {
        hoverTarget: eventArea
    }
}

import QtQuick
import qs.common
import qs.common.widgets
/*
 TODO: Malfunctioned
*/
BarGroup {
    id: root
    color: "transparent"
    implicitSize: 28

    RippleButtonWithIcon {
        id: button
        anchors.centerIn: parent
        materialIcon: {
            const dir = {
                "top": "down",
                "right": "left",
                "left": "right",
                "bottom": "up"
            }[root.position];
            return "chevron_" + dir;
        }
        implicitSize: 28
        buttonRadius: Rounding.small
        releaseAction: () => toggled = !toggled
        colBackground: Colors.colLayer2

        TrayGroup {
            hoverTarget: button
            alternateVisibilityCondition: button.toggled
        }
    }
}

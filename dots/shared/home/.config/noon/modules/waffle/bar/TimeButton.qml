import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.common
import qs.modules.waffle.looks

BarButton {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    rightInset: 12 // For now this is the rightmost button. Desktop peek is useless. (for now)
    leftPadding: 12
    rightPadding: 22

    checked: Globals.waffle.sidebarRightOpen
    onClicked: {
        Globals.waffle.sidebarRightOpen = !Globals.waffle.sidebarRightOpen;
    }

    contentItem: Item {
        // anchors.centerIn: parent
        implicitHeight: contentLayout.implicitHeight
        implicitWidth: contentLayout.implicitWidth
        Row {
            id: contentLayout
            anchors.centerIn: parent
            spacing: 7
            
            Column {
                anchors.verticalCenter: parent.verticalCenter
                WText {
                    anchors.right: parent.right
                    text: Qt.formatTime(clock.date, "hh:mm")
                }
                WText {
                    anchors.right: parent.right
                    text: Qt.formatDate(clock.date, "M/d/yyyy")
                }
            }
            FluentIcon {
                visible: Notifications.silent
                anchors.verticalCenter: parent.verticalCenter
                icon: "alert-snooze"
                implicitSize: 18
                filled: true
            }
        }
    }

    BarToolTip {
        id: tooltip
        extraVisibleCondition: root.shouldShowTooltip
        text: `${Qt.locale().toString(clock.date, "dddd, MMMM d, yyyy")}\n\n${Qt.locale().toString(clock.date, "ddd hh:mm AP")}`
    }
}
